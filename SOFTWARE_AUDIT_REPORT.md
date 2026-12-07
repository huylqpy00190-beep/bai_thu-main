# 📋 BÁO CÁO KIỂM ĐỊNH CHẤT LƯỢNG PHẦN MỀM TOÀN DIỆN (SOFTWARE AUDIT REPORT)

- **Dự án:** Hệ thống Gọi món tại bàn & Quản trị Bán hàng Nhà hàng (**Restaurant POS**)
- **Thư mục dự án:** `/Users/aigen/Downloads/bai_thu-main` (hệ thống chính tại `myapp/`)
- **Vai trò thực hiện:** Senior QA Engineer + Senior Fullstack Developer
- **Môi trường kiểm thử thực tế:**
  - **Hệ điều hành & SDK:** macOS (`arm64`) • Flutter `3.50.1` • Dart `3.14.0`
  - **Hạ tầng Docker đang chạy:** `restaurant_mysql` (`MySQL 8.4`, cổng `3308`), `restaurant_backend` (`Dart Shelf`, cổng `8082`), `restaurant_frontend` (`Nginx + Flutter Web`, cổng `8083`)
- **Nguyên tắc kiểm định:** 100% nhận định, trạng thái PASS/FAIL và mức độ nghiêm trọng trong báo cáo đều dựa trên đọc hiểu toàn bộ mã nguồn và bằng chứng thực thi kiểm thử thực tế; không chỉnh sửa bất kỳ file mã nguồn hiện hữu nào của dự án.

---

## MỤC LỤC

1. [Tổng quan dự án](#1-tổng-quan-dự-án)
2. [Danh sách module đã kiểm tra](#2-danh-sách-module-đã-kiểm-tra)
3. [Danh sách chức năng đã kiểm thử](#3-danh-sách-chức-năng-đã-kiểm-thử)
4. [Chi tiết các lỗi phát hiện (Nguyên nhân, Vị trí code, Cách tái hiện, Mức độ & Phương án sửa)](#4-chi-tiết-các-lỗi-phát-hiện)
   - [4.1. Nhóm mức độ CRITICAL (4 lỗi)](#41-nhóm-mức-độ-critical-nghiêm-trọng-tối-đa)
   - [4.2. Nhóm mức độ HIGH (13 lỗi)](#42-nhóm-mức-độ-high-nghiêm-trọng-cao)
   - [4.3. Nhóm mức độ MEDIUM (11 lỗi)](#43-nhóm-mức-độ-medium-trung-bình)
   - [4.4. Nhóm mức độ LOW (4 lỗi)](#44-nhóm-mức-độ-low-thấp--nợ-kỹ-thuật)
5. [Lộ trình đề xuất khắc phục tổng thể](#5-lộ-trình-đề-xuất-khắc-phục-tổng-thể)
6. [Những chức năng chưa thể kiểm tra và lý do](#6-những-chức-năng-chưa-thể-kiểm-tra-và-lý-do)
7. [Kết luận & Đánh giá tổng thể chất lượng phần mềm (Giai đoạn 4)](#7-kết-luận--đánh-giá-tổng-thể-chất-lượng-phần-mềm-giai-đoạn-4)

---

## 1. Tổng quan dự án

### 1.1. Mục tiêu hệ thống
**Restaurant POS** là phần mềm quản lý bán hàng và vận hành nhà hàng tích hợp hai không gian sử dụng trên cùng một mã nguồn:
1. **Không gian Thực khách (`/`, `/customer`):** Cho phép khách tại bàn quét mã/truy cập Web để xem thực đơn 2 cấp, nhận khuyến mãi Giờ vàng tự động, chọn bàn trống, ghi chú khẩu vị, áp mã giảm giá và theo dõi trạng thái đơn theo thời gian thực (riêng tư theo từng phiên trình duyệt/thiết bị thông qua `client_token`).
2. **Không gian Nội bộ Nhà hàng (`/login`, `/layout`, `/dashboard`, CRUD & Hệ thống):** Phục vụ Thu ngân (`CASHIER`), Quản lý (`MANAGER`) và Quản trị viên (`ADMIN`) thực hiện bán hàng tại quầy POS, quản lý sơ đồ bàn/khu vực, bố trí nút bán nhanh, quản trị thực đơn/thuế/khuyến mãi, phân quyền vai trò (RBAC), đối soát báo cáo doanh thu, xử lý thùng rác xóa mềm có lý do và sao lưu/khôi phục dữ liệu SQL.

### 1.2. Kiến trúc & Công nghệ sử dụng (Tech Stack)

| Tầng | Công nghệ & Thư viện | Chi tiết triển khai thực tế |
|---|---|---|
| **Frontend** | **Flutter `3.50.1`** (Dart `^3.11.0`, Material 3) | Điều hướng SPA bằng `go_router ^14.2.0`; biểu đồ `fl_chart ^0.69.0`; HTTP REST `http ^1.6.0`; đồng bộ thời gian thực `web_socket_channel ^2.4.0`; lưu phiên đăng nhập qua `shared_preferences ^2.5.6`; cô lập phiên khách hàng trên Web qua `sessionStorage` + `window.name` (`dart:js_interop`); chọn và nén ảnh qua HTML5 Canvas (Web) và `MethodChannel('app.pos/local_image_picker')` (iOS/macOS). |
| **Reverse Proxy** | **Nginx (`nginx:alpine`)** | Đóng gói bản build Flutter Web tại container cổng `80` (publish `8083`), xử lý SPA fallback về `/index.html`, tắt cache các tệp khởi động Flutter và chuyển tiếp `/api/` + `/ws` sang container Backend. |
| **Backend** | **Dart `3.14.0` + `shelf ^1.4.1`** | Kiến trúc Monolith đơn tệp (`myapp/backend/bin/server.dart` — `4.439` dòng), định tuyến bằng `shelf_router ^1.1.4`, WebSocket qua `shelf_web_socket ^1.0.4`, xác thực JWT HS256 (`dart_jsonwebtoken ^2.12.0`, thời hạn 7 ngày), băm mật khẩu `bcrypt ^1.1.3`. Tích hợp `mysqldump` / `mysql` CLI để sao lưu và khôi phục CSDL. |
| **Database** | **MySQL `8.4`** (`InnoDB`, `utf8mb4`) | Container `restaurant_mysql` (publish `127.0.0.1:3308:3306`), gồm **29 bảng**, kết nối qua driver `mysql1 ^0.23.0` theo cơ chế 1 kết nối duy nhất tuần tự hóa bằng hàng đợi Future (`_tail`), tự động kết nối lại sau `45s` nhàn rỗi hoặc khi đứt socket. |

### 1.3. Hiện trạng cấu trúc thư mục
- Toàn bộ mã nguồn vận hành thực tế nằm trong thư mục con [myapp/](file:///Users/aigen/Downloads/bai_thu-main/myapp) (`myapp/backend/`, `myapp/frontend/`, `myapp/backups/`, `myapp/docker-compose.yml`).
- Thư mục gốc của kho mã vẫn tồn tại các tệp khung dự án cũ không còn sử dụng ([docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/docker-compose.yml) cấu hình MS SQL Server 2022, [pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/pubspec.yaml) rỗng thiếu thư mục `lib/`, thư mục rỗng `login_app/`), cùng tệp dump PostgreSQL cũ [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql) nằm lẫn trong `myapp/frontend/`.

---

## 2. Danh sách module đã kiểm tra

Toàn bộ **10/10 phân hệ (modules)** trong dự án đã được đọc mã nguồn 100% và đưa vào kiểm định thực tế:

| Mã Module | Tên Module | Các thành phần Frontend liên quan | Các Endpoint Backend & Bảng DB chính |
|---|---|---|---|
| **MOD-01** | **Cổng chào & Trạng thái Quán** | [landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart) | `GET /public/store`, `GET /public/menu`, `GET /public/tables` • `store_settings`, `dining_tables`, `products` |
| **MOD-02** | **Thực khách Đặt món tại bàn** | [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart), [coupon_helper.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/coupon_helper.dart), [happy_hour_helper.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/happy_hour_helper.dart), [item_note_helper.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/item_note_helper.dart), [customer_session_storage.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/customer_session_storage.dart) | `POST /public/orders`, `GET /public/orders/:code` • `orders`, `order_items`, `customers`, `coupons`, `coupon_usages`, `happy_hours` |
| **MOD-03** | **Xác thực, Nhân sự & Phân quyền (RBAC)** | [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart), [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart), [roles_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/roles_page.dart), [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart), [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart) | `POST /login`, `POST /register`, `GET /me`, `GET/POST /employees`, `GET/PUT /permissions`, `CRUD /roles` • `users`, `roles`, `permissions`, `user_roles`, `role_permissions` |
| **MOD-04** | **Bán hàng POS, Sơ đồ bàn & Bố trí nút** | [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart), [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart) | `POST /orders`, `POST /orders/:id/checkout`, `CRUD /layout`, `PUT /layout/reorder`, `WS /ws` • `orders`, `order_items`, `payments`, `inventory_transactions`, `sale_layouts` |
| **MOD-05** | **Quản trị Thực đơn, Bàn, Thuế & Khuyến mãi** | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart), [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart), [category_tree.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/category_tree.dart) | `CRUD /products`, `/categories`, `/tables`, `/areas`, `/tax-rates`, `/spices`, `/item-notes`, `/happy-hours`, `/customers`, `/coupons`, `/payment-methods`, `/devices` |
| **MOD-06** | **Tải lên & Phục vụ Hình ảnh Mặt hàng** | [local_image_picker.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/local_image_picker.dart), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `POST /uploads/image`, `GET /public/uploads/:name` • Volume `/backups/uploads` |
| **MOD-07** | **Tổng quan Kinh doanh & Hệ thống Báo cáo** | [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart), [date_range_bar.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/date_range_bar.dart) | `GET /dashboard/summary`, `GET /reports/orders`, `GET /reports/payments`, `GET /reports/range`, `GET /reports/monthly` |
| **MOD-08** | **Thùng rác Lý do Xóa/Trả (Soft Delete)** | [void_reasons_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/void_reasons_page.dart) | `GET /void-reasons`, `GET /void-reasons/:id/relations`, `POST /void-reasons/:id/restore`, `DELETE /void-reasons/:id` • `deleted_records` |
| **MOD-09** | **Cấu hình Cửa hàng & Sao lưu/Khôi phục** | [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart), [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart) | `GET/PUT /settings`, `GET/POST /backups`, `POST /backups/restore` • `store_settings`, `/backups/*.sql` |
| **MOD-10** | **Hạ tầng Docker, Reverse Proxy & Database** | [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf), [Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/Dockerfile) | [docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml), [Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile), lớp `Db` / `initDatabase` / `seed` trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) |

---

## 3. Danh sách chức năng đã kiểm thử

### 3.1. Các bộ công cụ kiểm thử đã chạy thực tế
1. **Static Analysis:** `dart analyze .` (root), `dart analyze` (`myapp/backend`), `flutter analyze` (`myapp/frontend`).
2. **Backend Integration Test sẵn có:** `docker exec restaurant_backend dart run test/p0_critical_test.dart`.
3. **Frontend Widget & Responsive Test sẵn có:** `flutter test test/widget_test.dart test/responsive_audit_test.dart` (`26/26` kịch bản cơ bản).
4. **Live API, RBAC, Security & Concurrency Test Suite:** Thực thi trực tiếp `39` kịch bản E2E trên cổng `:8082` và `:8083`.
5. **Database Resilience, Query Plan & Isolated Restore Test:** Kiểm thử ngắt kết nối `KILL <conn_id>`, phân tích `EXPLAIN` truy vấn báo cáo, và khôi phục thực nghiệm bản `.sql` trên MySQL `8.4`.
6. **Deep UI, Business Logic & Multi-Device Widget Test Suite:** Thực thi `17` kịch bản kiểm thử sâu trên `8` độ phân giải Điện thoại (`320x640`, `375x812`), Máy tính bảng (`768x1024`, `820x1180`, `960x800`, `1024x768`) và Máy tính (`1280x800`, `1440x900`).

### 3.2. Ma trận kết quả kiểm thử chức năng

| STT | Nhóm chức năng kiểm thử | Các trường hợp đã kiểm tra | Kết quả | Tham chiếu lỗi |
|---|---|---|---|---|
| 1 | Đăng nhập JWT & Chặn tự đăng ký `/register` | Đăng nhập đúng/sai, dữ liệu trống, JSON lỗi cú pháp, chặn `/register` khi đã có user, brute-force 15 lần liên tiếp | ⚠️ **PASS một phần / FAIL bảo mật & lỗi 500** | `BUG-08`, `BUG-13`, `BUG-24` |
| 2 | Quản lý Nhân viên & Thu hồi quyền truy cập | Xem danh sách, lọc, thêm nhân viên mới, kiểm tra tài khoản bị khóa (`is_active = 0`) gọi lại API bằng JWT cũ, thử gọi sửa/khóa nhân viên | ❌ **FAIL** | `BUG-04`, `BUG-10`, `BUG-25` |
| 3 | Phân quyền theo vai trò (RBAC Matrix) | Ma trận quyền `ADMIN` / `MANAGER` / `CASHIER` trên API & UI (`RolesPage`, `AppShell`, `CrudPage`, `/roles`, `/tables`) | ❌ **FAIL** | `BUG-05`, `BUG-12`, `BUG-21`, `BUG-22` |
| 4 | Cổng chào `/` & Thông tin quán công khai | Hiển thị thương hiệu, số bàn trống, món nổi bật còn kho, xử lý khi mất mạng API, kiểm tra cờ đóng/mở cửa `is_open` | ⚠️ **PASS UI / FAIL `is_open` giả** | `BUG-10` |
| 5 | Thực khách đặt món tại bàn (`/customer`) | Lọc nhóm cha-con, tìm kiếm, chi tiết món, ghi chú thông minh, Giờ vàng, mã giảm giá, tính thuế VAT, cô lập `client_token`, chống đặt trùng bàn đồng thời (5 request song song), đặt vượt kho giữa 2 bàn | ⚠️ **PASS cốt lõi / FAIL giữ chỗ kho** | `BUG-06` |
| 6 | Bán hàng tại quầy POS (`/layout`) | Chọn bàn, thêm món, tính tiền & thuế VAT, chuyển đổi qua lại giữa các bàn, lưu đơn nhiều lần, lọc đơn theo trạng thái, bán món hết kho (`stock = 0`) | ❌ **FAIL** | `BUG-02`, `BUG-07`, `BUG-14`, `BUG-15`, `BUG-18` |
| 7 | Thanh toán & Trả bàn trên POS | Chống thanh toán trùng (4 request song song), giải phóng bàn trống đơn, áp mã giảm giá cho bàn có nhiều đơn mở | ❌ **FAIL khi tách nhiều đơn** | `BUG-09` |
| 8 | Đồng bộ Realtime WebSocket (`/ws` & `/api/ws`) | Kết nối qua Nginx Web (`:8083/api/ws`), kết nối trực tiếp Backend (`:8082/ws`), kiểm tra xác thực kết nối WebSocket | ❌ **FAIL** | `BUG-03`, `BUG-11`, `BUG-28` |
| 9 | Quản trị 12 Danh mục dùng chung (`CrudPage`) | Phân trang, tìm kiếm, chống SQL Injection, cây danh mục 2 tầng, thêm/sửa dữ liệu rỗng/âm/sai IP qua API, cấu hình cột trên UI, validate Giờ vàng qua đêm | ❌ **FAIL validate API & thiếu cột** | `BUG-16`, `BUG-19`, `BUG-26`, `BUG-27` |
| 10 | Upload & Phục vụ ảnh mặt hàng | Upload PNG hợp lệ, chặn Path Traversal `..%2F`, thử tải file chứa mã `<script>` giả mạo đuôi `.png` | ❌ **FAIL kiểm tra nội dung file** | `BUG-17` |
| 11 | Dashboard & 4 Báo cáo doanh thu | Doanh thu theo khoảng ngày, kỳ trống (`0` đơn), đếm KPI Sản phẩm, bộ lọc ngày/năm trên `/range` & `/monthly`, `EXPLAIN` hiệu năng SQL | ❌ **FAIL KPI, thiếu bộ lọc & Full Scan** | `BUG-20`, `BUG-23`, `BUG-28` |
| 12 | Thùng rác Xóa mềm / Hoàn lại / Xóa vĩnh viễn | Xóa mềm kèm lý do, kiểm tra liên kết hóa đơn (`relations`), khôi phục (`restore`), xóa vĩnh viễn tự gỡ khóa ngoại `SET NULL` bảo toàn doanh thu | ✅ **PASS hoàn toàn** | — |
| 13 | Cấu hình cửa hàng & Sao lưu / Khôi phục DB | Tạo bản sao lưu `.sql`, chặn Path Traversal tên file, khôi phục thực tế file `.sql` hiện có, kiểm tra kết nối lại MySQL sau lệnh `KILL` | ❌ **FAIL sập DB sau Restore** | `BUG-01`, `BUG-16`, `BUG-25` |
| 14 | Hiển thị đa thiết bị (Phone / Tablet / Desktop) | Kiểm tra trên 8 khung màn hình (`320px` → `1440px`) cho toàn bộ trang khách hàng, POS và quản trị | ⚠️ **Đạt 7/8 cỡ / Tràn lề ở `960x800`** | `BUG-25` |

---

## 4. Chi tiết các lỗi phát hiện

### Tóm tắt thống kê theo mức độ nghiêm trọng

| Mức độ nghiêm trọng | Số lượng | Ý nghĩa tác động |
|---|---|---|
| 🔴 **Critical** | **4** | Làm sập toàn bộ hệ thống sau khôi phục, tính sai tiền thuế VAT tại quầy thu ngân, đứt gãy hoàn toàn kênh Realtime trên bản Web Production, hoặc cho phép xóa cứng vai trò hệ thống trái phép. |
| 🟠 **High** | **13** | Lỗ hổng xác thực/thu hồi quyền nhân viên nghỉ việc, bán vượt tồn kho, rò rỉ giỏ hàng giữa các bàn, gãy thanh toán khi áp mã giảm giá, lộ dữ liệu nội bộ qua WebSocket, upload file giả mạo ảnh, lỗi `HTTP 500` và thiếu tính năng quản trị cốt lõi. |
| 🟡 **Medium** | **11** | Sai chỉ số KPI, mất bộ lọc thời gian báo cáo, lọc sai trạng thái đơn hủy, lộ nút/menu quản trị trên giao diện Thu ngân, tràn khung giao diện Tablet ngang `960x800`, thiếu cột cấu hình danh mục và vấn đề hiệu năng truy vấn/polling. |
| 🔵 **Low** | **4** | Cảnh báo thư viện/hàm deprecated khi phân tích tĩnh, lệch tên biến môi trường trong tài liệu, tệp khung thừa ở thư mục gốc và tệp `.sql` nhạy cảm lưu trong Git. |
| **Tổng cộng** | **32 lỗi** | Đã có đầy đủ bằng chứng tái hiện thực nghiệm 100%. |

---

### 4.1. Nhóm mức độ CRITICAL (Nghiêm trọng tối đa)

#### 🔴 [BUG-01] Khôi phục dữ liệu sao lưu (`POST /backups/restore`) làm sập toàn bộ API do mất cột `deleted_at` và bảng `deleted_records`
- **Mức độ nghiêm trọng:** **Critical**
- **Nguyên nhân lỗi:** Endpoint `POST /backups/restore` dùng tiện ích `mysql` nạp trực tiếp tệp `.sql` (trong đó chứa lệnh `DROP TABLE` và `CREATE TABLE` theo cấu trúc tại thời điểm sao lưu cũ) nhưng **không gọi lại hàm `initDatabase(db)` và `seed(db)`** sau khi nạp xong. Toàn bộ 3 bản sao lưu hiện có trong `myapp/backups/` được xuất từ phiên bản schema cũ chưa có cột xóa mềm `deleted_at` và bảng `deleted_records`, trong khi mọi câu lệnh `SELECT` hiện tại của Backend đều lọc `WHERE deleted_at IS NULL`.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3501-L3534) (`myapp/backend/bin/server.dart`, dòng `3501–3534`)
  - Các tệp sao lưu thực tế trong [myapp/backups/](file:///Users/aigen/Downloads/bai_thu-main/myapp/backups)
- **Cách tái hiện lỗi:**
  1. Đăng nhập tài khoản `ADMIN`, mở trang **Sao lưu / khôi phục** (`/backup`) hoặc gọi `POST /backups/restore` với body `{"file": "restaurant_2026-12-05T06-36-33-993975Z.sql"}`.
  2. Gọi tiếp bất kỳ API danh mục/thực đơn nào như `GET /products` hoặc `GET /public/menu`.
  3. **Kết quả thực tế:** MySQL ném lỗi `ERROR 1054 (42S22): Unknown column 'products.deleted_at' in 'where clause'`, toàn bộ hệ thống ngừng hoạt động (`HTTP 500`).
- **Đề xuất phương án sửa:**
  - Ngay sau khi tiến trình `mysql` nạp file `.sql` trả về `exitCode == 0` trong `POST /backups/restore`, bắt buộc gọi lại `await initDatabase(db); await seed(db);` để tự động bổ sung đầy đủ các bảng/cột mới còn thiếu, đồng thời ghi nhận lịch sử vào bảng `backup_logs`.

---

#### 🔴 [BUG-02] Màn hình Bán hàng POS bỏ sót tiền thuế VAT (`tax_percent`), gây lệch tiền thu giữa giao diện Thu ngân và Database
- **Mức độ nghiêm trọng:** **Critical**
- **Nguyên nhân lỗi:** Lớp `_PosCartLine` trên Frontend chỉ nhân `unitPrice * qty` mà không lưu hay tính `tax_percent` của mặt hàng. Do đó, biến `_posCartTotal` và tổng tiền hiển thị trên khay hóa đơn lẫn hộp thoại xác nhận thu tiền đều là giá **chưa thuế**. Ngược lại, khi bấm **Lưu đơn** hoặc **Thanh toán**, Backend (`POST /orders`) tự động truy vấn `tax_rates` của từng món để cộng thêm tiền thuế VAT vào `orders.tax_amount`, `orders.total_amount` và `payments.amount`.
- **File và vị trí code liên quan:**
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L15-L32) (`class _PosCartLine`, dòng `15–32`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L477-L535) (tính `_posCartTotal` & `grandPayable`, dòng `477–535`)
  - Đối chiếu Backend tính thuế tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2117-L2165) (dòng `2117–2165`)
- **Cách tái hiện lỗi:**
  1. Tạo mặt hàng giá `100.000 đ` gắn mức thuế `VAT 10%` (không bật Giờ vàng).
  2. Đăng nhập POS (`/layout`), chọn 1 bàn trống và bấm thêm 1 phần món trên vào khay hóa đơn.
  3. Quan sát khay hóa đơn bên phải và bấm nút **Thanh toán**.
  4. **Kết quả thực tế:** Giao diện POS hiển thị `Tạm tính: 100.000 đ` và `TỔNG THANH TOÁN: 100.000 đ` (thu ngân chỉ thu khách `100.000 đ`), nhưng sau khi xác nhận, hóa đơn lưu trong DB và báo cáo doanh thu ghi nhận `110.000 đ` (lệch két `10.000 đ`).
- **Đề xuất phương án sửa:**
  - Bổ sung trường `taxPercent` vào `_PosCartLine` (đọc từ `product['tax_percent']` hoặc tra theo `tax_rate_id` từ danh sách `taxRates` đã tải trên `SaleLayoutPage`), tính `lineTax = (effectiveUnitPrice * qty * taxPercent / 100)` đồng nhất với `CustomerHomePage` và hiển thị rõ 3 dòng: `Tạm tính`, `Thuế VAT`, `Tổng thanh toán` trên khay POS và hộp thoại thu tiền.

---

#### 🔴 [BUG-03] Đứt gãy hoàn toàn kết nối WebSocket Realtime trên bản Web Docker (`:8083`) do xung đột cấu hình Nginx
- **Mức độ nghiêm trọng:** **Critical**
- **Nguyên nhân lỗi:** Khi build Flutter Web (`kIsWeb == true`), `Api.base` có giá trị `'/api'`. Cả `RealtimeSync` lẫn `SaleLayoutPage` ghép chuỗi tạo URL WebSocket là `ws://<host>:8083/api/ws`. Trong `nginx.conf`, block `location ^~ /api/` có độ ưu tiên khớp tiền tố cao và đặt cứng `proxy_set_header Connection "";` (phục vụ HTTP keepalive, không có header `Upgrade`), sau đó cắt `/api/` đẩy sang Backend `GET /ws` như một HTTP thường. Vì route `/ws` trên Shelf yêu cầu header nâng cấp WebSocket hợp lệ nên trả về lỗi `404`, trong khi block `location /ws` cấu hình đúng `Upgrade` ở bên dưới không bao giờ được gọi tới.
- **File và vị trí code liên quan:**
  - [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L9-L36) (`myapp/frontend/nginx.conf`, dòng `9–36`)
  - [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart#L54-L66) (dòng `54–66`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L168-L179) (dòng `168–179`)
- **Cách tái hiện lỗi:**
  1. Mở trình duyệt truy cập `http://localhost:8083` hoặc chạy kết nối WebSocket tới `ws://127.0.0.1:8083/api/ws`.
  2. Kiểm tra `docker logs restaurant_backend --tail 20`.
  3. **Kết quả thực tế:** Kết nối thất bại với `HTTP 404`, log container Backend ghi nhận `GET [404] /ws` lặp lại liên tục mỗi 4 giây; thông báo đơn mới thời gian thực qua WebSocket hoàn toàn không hoạt động trên bản Web.
- **Đề xuất phương án sửa:**
  - Thêm block `location = /api/ws` (hoặc `location ^~ /api/ws`) đặt **phía trước** `location ^~ /api/` trong `nginx.conf` với đầy đủ `proxy_http_version 1.1;`, `proxy_set_header Upgrade $http_upgrade;`, `proxy_set_header Connection "Upgrade";` và `proxy_pass http://backend:8080/ws;`.

---

#### 🔴 [BUG-05] Mâu thuẫn phân quyền nghiêm trọng ở vai trò `MANAGER` và cho phép xóa cứng vai trò hệ thống qua `/roles`
- **Mức độ nghiêm trọng:** **Critical**
- **Nguyên nhân lỗi:**
  1. Trên trang **Phân quyền (vai trò)** (`/roles`), giao diện đọc mảng quyền từ bảng `role_permissions` (trong đó `seed()` không gán quyền nào cho `MANAGER`, hiển thị `0/36 quyền`) và cho phép Admin bật/tắt từng quyền cho `MANAGER`. Tuy nhiên ở Backend, cả hai hàm `canRead()` và `canWrite()` đều gán cứng `if (role == 'ADMIN' || role == 'MANAGER') return true;`, bỏ qua hoàn toàn bảng `role_permissions`.
  2. Nghiêm trọng hơn, Backend đăng ký `crud(router, db, 'roles', 'roles', 'role_id', ..., softDelete: false)` đi qua `canWrite()` thay vì `isAdmin()`. Do đó một tài khoản `MANAGER` có thể gọi trực tiếp `POST /roles`, `PUT /roles/:id` hoặc `DELETE /roles/:id` để **xóa cứng (hard-delete)** các vai trò hệ thống khỏi bảng `roles`!
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L920-L958) (`canWrite` & `canRead`, dòng `920–958`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3249-L3257) (`crud` cho bảng `roles` với `softDelete: false`, dòng `3249–3257`)
  - [roles_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/roles_page.dart#L139-L165) (dòng `139–165`)
- **Cách tái hiện lỗi:**
  1. Đăng nhập Admin, vào `/roles`: thấy vai trò `MANAGER` đang có `0` quyền được bật.
  2. Đăng nhập bằng tài khoản có vai trò `MANAGER`, gọi `POST /roles` với `{"role_name": "HACK_ROLE"}` rồi gọi `DELETE /roles/<id>`.
  3. **Kết quả thực tế:** Cả `POST /roles` (`HTTP 201`) và `DELETE /roles/<id>` (`HTTP 200`) đều thành công dù `MANAGER` có `0` quyền trong `role_permissions`.
- **Đề xuất phương án sửa:**
  - Chỉ giữ đặc quyền vượt kiểm tra cố định cho `ADMIN` (`if (role == 'ADMIN') return true;`), để `MANAGER` kiểm tra quyền thực tế từ bảng `role_permissions` (và bổ sung tập quyền mặc định hợp lý cho `MANAGER` trong hàm `seed()`).
  - Khóa toàn bộ các thao tác thêm/sửa/xóa trên `/roles` chỉ dành riêng cho `ADMIN` và chặn tuyệt đối việc xóa/đổi tên 3 vai trò gốc (`ADMIN`, `MANAGER`, `CASHIER`).

---

### 4.2. Nhóm mức độ HIGH (Nghiêm trọng cao)

#### 🟠 [BUG-04] Tài khoản nhân viên đã bị khóa (`is_active = 0`) hoặc đổi vai trò vẫn truy cập được dữ liệu nội bộ suốt 7 ngày
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Middleware `auth()` chỉ kiểm tra chữ ký JWT (`_tryVerifyBearerToken`) và đọc `id`, `role` tĩnh bên trong payload token (có hạn 7 ngày) mà không đối chiếu trạng thái `users.is_active` và vai trò hiện hành trong Database (ngoại trừ 2 route `/me` và `POST /orders` có viết kiểm tra riêng).
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L901-L918) (`Middleware auth()`, dòng `901–918`)
- **Cách tái hiện lỗi:**
  1. Đăng nhập tài khoản nhân viên để lấy JWT token.
  2. Cập nhật `UPDATE users SET is_active = 0 WHERE user_id = <id>` trong CSDL.
  3. Dùng lại JWT cũ gọi `GET /dashboard/summary`, `GET /reports/orders`, `GET /products`.
  4. **Kết quả thực tế:** Tất cả đều trả về `HTTP 200` kèm toàn bộ dữ liệu doanh thu và đơn hàng của quán.
- **Đề xuất phương án sửa:**
  - Trong middleware `auth(db)` (hoặc bộ đệm ngắn hạn 5–10 giây tự xóa khi cập nhật nhân sự), truy vấn `users.is_active` và `roles.role_name` mới nhất từ DB; trả về `HTTP 401/403` ngay lập tức nếu `is_active == 0` và gắn `role` thực tế vào `req.context['user']`.

---

#### 🟠 [BUG-06] Thực khách tại nhiều bàn có thể đặt vượt quá số lượng tồn kho thực tế (`stock_quantity`)
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** `POST /public/orders` kiểm tra `quantity > stock_quantity` dựa trên cột `products.stock_quantity`, nhưng cột này **chỉ bị trừ khi thu ngân hoàn tất thanh toán** (`_executeOrderCheckoutInTx`). Số lượng món đang nằm trong các đơn `OPEN` / `CONFIRMED` / `PREPARING` chưa thanh toán không được cộng dồn để giữ chỗ tồn kho.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4028-L4047) (`POST /public/orders`, dòng `4028–4047`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1614-L1634) (`_executeOrderCheckoutInTx`, dòng `1614–1634`)
- **Cách tái hiện lỗi:**
  1. Tạo mặt hàng có `stock_quantity = 2`.
  2. Khách ở **Bàn 1** gửi đơn `POST /public/orders` đặt `2` phần → Thành công (`HTTP 201`, đơn đang `OPEN`).
  3. Khách ở **Bàn 2** tiếp tục gửi đơn `POST /public/orders` đặt `2` phần món đó → **Vẫn thành công (`HTTP 201`)**.
  4. **Kết quả thực tế:** Nhà hàng nhận tổng cộng `4` phần đặt hàng trong khi kho chỉ còn `2` phần.
- **Đề xuất phương án sửa:**
  - Trong transaction đặt món (`FOR UPDATE` trên dòng `products`), tính tồn kho khả dụng = `products.stock_quantity - SUM(order_items.quantity của các đơn chưa COMPLETED/CANCELLED)` (hoặc trừ kho ngay khi tạo đơn và hoàn kho khi hủy đơn/hủy món). Áp dụng đồng bộ công thức tồn kho khả dụng này lên `GET /public/menu`.

---

#### 🟠 [BUG-07] Rò rỉ khay món tạm tính (`_posCart`), mã giảm giá và ghi chú giữa các bàn trên màn hình POS
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** `SaleLayoutPage` lưu giỏ hàng tạm tính trong một biến duy nhất `final Map<int, _PosCartLine> _posCart` cùng `_selectedPosCouponCode` và `_posOrderNoteCtrl` cho toàn màn hình, thay vì tách state theo từng `selectedTableId`. Khi thu ngân nhấn chuyển từ bàn này sang bàn khác, `_posCart` không được lưu tách riêng theo bàn mà giữ nguyên trên bàn mới.
- **File và vị trí code liên quan:**
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L90-L98) (khai báo `_selectedPosCouponCode`, `_posCart`, dòng `90–98`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L1560-L1595) (sự kiện chọn bàn không tách nháp theo `table_id`)
- **Cách tái hiện lỗi:**
  1. Trên màn hình POS (`/layout`), bấm chọn **Bàn A1** rồi chọn 5 món (`250.000 đ`) vào khay tạm tính (chưa bấm Lưu đơn).
  2. Bấm sang **Bàn A2** ở cột sơ đồ bàn.
  3. **Kết quả thực tế:** Tiêu đề khay hóa đơn đổi thành `Hóa đơn • Bàn A2`, nhưng cả 5 món (`250.000 đ`) của Bàn A1 vẫn nằm nguyên trong khay và nếu bấm **Thanh toán** sẽ ghi nhầm hóa đơn sang Bàn A2.
- **Đề xuất phương án sửa:**
  - Chuyển cấu trúc lưu nháp sang `Map<int, TableDraftState> _draftByTableId` (bao gồm `cartLines`, `couponCode`, `orderNote` riêng cho từng `table_id`).

---

#### 🟠 [BUG-08] Gửi JSON sai cú pháp vào `POST /login` (và các endpoint thiếu bẫy `FormatException`) gây lỗi máy chủ `HTTP 500`
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Hàm `readJson(Request r)` gọi `jsonDecode(raw)` trực tiếp. Trong `POST /login` (và một số route khác như `/settings`, `/permissions`, `/backups/restore`), khối xử lý không bọc `try / on FormatException`, khiến Shelf ném ngoại lệ chưa bắt và trả về `500 Internal Server Error`.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L99-L105) (`readJson`, dòng `99–105`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1900-L1952) (`POST /login`, dòng `1900–1952`)
- **Cách tái hiện lỗi:**
  1. Gửi request: `curl -i -X POST http://127.0.0.1:8082/login -H "Content-Type: application/json" -d "{not_json"`.
  2. **Kết quả thực tế:** Server trả `HTTP/1.1 500 Internal Server Error` thay vì `HTTP 400 Bad Request`.
- **Đề xuất phương án sửa:**
  - Bắt `FormatException` tập trung ở middleware xử lý lỗi toàn cục (hoặc chuẩn hóa `readJson` ném ngoại lệ miền `BadRequestException('Dữ liệu JSON không hợp lệ')` để middleware chuyển thành `js(400, {'error': ...})`).

---

#### 🟠 [BUG-09] Gãy thanh toán hoặc hụt tiền giảm giá khi áp Mã giảm giá cho bàn có nhiều đơn mở (Checkout không nguyên tử)
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Khi một bàn gọi món nhiều đợt (sinh ra nhiều bản ghi `orders` đang `OPEN`), giao diện POS cộng tổng tiền tất cả các đơn trên bàn (`combinedSubtotal`) để xét điều kiện `min_order` và tính mức giảm `%` của coupon. Tuy nhiên khi bấm **Xác nhận thu tiền**, Frontend lại gọi vòng lặp HTTP rời rạc `POST /orders/<id>/checkout` cho từng đơn và chỉ đính kèm `coupon_code` vào **1 đơn đơn lẻ**. Nếu đơn lẻ đó nhỏ hơn `min_order`, Backend từ chối `HTTP 400` giữa chừng (khi đơn trước đó có thể đã bị thanh toán xong); hoặc nếu là mã giảm `%`, khách chỉ được giảm `%` trên 1 đơn lẻ thay vì tổng bàn như màn hình đã hiển thị!
- **File và vị trí code liên quan:**
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L491-L520) (tính giảm giá trên tổng gộp cả bàn, dòng `491–520`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L971-L1035) (thanh toán từng đơn qua vòng lặp HTTP, dòng `971–1035`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1486-L1545) (kiểm tra `min_order` trên từng đơn đơn lẻ, dòng `1486–1545`)
- **Cách tái hiện lỗi:**
  1. Tạo mã giảm giá có `min_order = 80.000 đ`, giảm `20.000 đ`.
  2. Trên cùng 1 bàn, tạo 2 đơn mở mỗi đơn `55.000 đ` (tổng bàn = `110.000 đ`).
  3. Chọn mã giảm giá trên POS → Giao diện báo hợp lệ và hiển thị giảm `20.000 đ`.
  4. Bấm **Thanh toán** → **Xác nhận thu tiền**.
  5. **Kết quả thực tế:** Backend trả lỗi `HTTP 400: Đơn hàng tối thiểu 80000 đ mới áp dụng được mã này`, quá trình thanh toán bàn bị đứt gãy.
- **Đề xuất phương án sửa:**
  - Bổ sung API thanh toán nguyên tử cấp bàn `POST /tables/<tableId>/checkout` (hoặc gộp các lần gọi thêm món vào chung 1 đơn `OPEN` duy nhất của bàn đó trong 1 DB Transaction) để tính thuế, mã giảm giá và tạo phiếu thu chính xác 100%.

---

#### 🟠 [BUG-10] Thiếu chức năng Khóa/Mở khóa/Cập nhật nhân viên và làm giả trạng thái Đóng/Mở cửa quán (`is_open`)
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:**
  1. Dù tài liệu `README.md` (mục 4.5) công bố hệ thống hỗ trợ *"Khóa / Mở khóa tài khoản nhân viên nghỉ việc"* và *"Cấu hình trạng thái Mở cửa / Tạm nghỉ"*, nhưng Backend chỉ cài đặt `GET /employees` và `POST /employees` (hoàn toàn thiếu `PUT /employees/<id>`), còn `EmployeesPage` không có nút Khóa/Mở khóa, Đổi vai trò hay Đặt lại mật khẩu.
  2. `GET /public/store` gán cứng `'display_config': {'is_open': true}`, và `StoreSettingsPage` không có công tắc đóng/mở cửa quán; ngay cả khi gửi `is_open: false` vào `PUT /settings`, hệ thống vẫn bỏ qua.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3263-L3340) (chỉ có `GET` & `POST /employees`, dòng `3263–3340`)
  - [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart#L436-L505) (bảng nhân viên không có cột Hành động, dòng `436–505`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3685-L3689) (hardcode `'is_open': true`, dòng `3685–3689`)
  - [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart)
- **Cách tái hiện lỗi:**
  1. Gọi `PUT /employees/2` với `{"is_active": 0}` → Nhận `HTTP 404 Route not found`. Mở trang `/employees` không có nút thao tác nào trên từng dòng nhân viên.
  2. Gọi `PUT /settings` với `{"is_open": false}` rồi gọi `GET /public/store` → `display_config.is_open` vẫn bằng `true`.
- **Đề xuất phương án sửa:**
  - Bổ sung `PUT /employees/<id>` (cập nhật `full_name`, `phone`, `role`, `is_active`, đặt lại mật khẩu, đồng thời chặn Admin tự khóa chính mình) và thêm cột thao tác trên `EmployeesPage`.
  - Lưu cột `is_open` trong bảng `store_settings`, thêm Switch bật/tắt trên `StoreSettingsPage`, trả đúng giá trị ở `GET /public/store` và chặn `POST /public/orders` khi `is_open == false`.

---

#### 🟠 [BUG-11] Kênh WebSocket `/ws` không xác thực và phát tán dữ liệu đơn hàng nội bộ cho mọi kết nối ẩn danh
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Middleware `auth()` loại trừ hoàn toàn đường dẫn `p == 'ws'`, và handler `router.get('/ws', webSocketHandler(...))` đưa mọi kết nối thẳng vào tập `_posClients` mà không kiểm tra token, sau đó phát quảng bá tất cả sự kiện `NEW_ORDER` (kèm tên bàn, tổng tiền, mã đơn), `POS_ORDER` và `DATA_CHANGED` tới mọi client đang mở kết nối.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L901-L910) (`p == 'ws'` bỏ qua `auth()`, dòng `901–910`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1691-L1701) (`router.get('/ws', ...)`, dòng `1691–1701`)
- **Cách tái hiện lỗi:**
  1. Từ một script không có token đăng nhập, mở kết nối WebSocket tới `ws://127.0.0.1:8082/ws`.
  2. Thực hiện thao tác cập nhật dữ liệu hoặc tạo đơn trên hệ thống.
  3. **Kết quả thực tế:** Client ẩn danh nhận đầy đủ JSON sự kiện nội bộ (`{"type":"DATA_CHANGED","segment":"tax-rates",...}`, `{"type":"NEW_ORDER",...}`).
- **Đề xuất phương án sửa:**
  - Tách kênh hoặc kiểm tra JWT qua query/message xác thực đầu tiên khi kết nối `/ws`: chỉ kết nối có JWT nhân viên hợp lệ mới được đưa vào `_posClients` để nhận sự kiện đơn hàng/doanh thu nội bộ; kết nối công khai (nếu dùng cho khách) chỉ được nhận tín hiệu làm mới thực đơn chung.

---

#### 🟠 [BUG-12] Tài khoản Thu ngân (`CASHIER`) có quyền tạo mới và xóa bàn ăn của nhà hàng
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Để Thu ngân có thể đổi trạng thái bàn trên sơ đồ POS, hàm `seed()` đã cấp quyền rộng `tables.write` cho vai trò `CASHIER`. Vì hàm `crud()` dùng chung kiểm tra `canWrite()` theo tiền tố `tables`, `CASHIER` nghiễm nhiên có toàn quyền gọi `POST /tables` (tạo bàn giả) và `DELETE /tables/<id>` (xóa bàn của quán vào thùng rác).
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L823-L831) (`seed` cấp `tables.write` cho `CASHIER`, dòng `823–831`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1140-L1245) (`POST` & `DELETE` trong `crud()`, dòng `1140–1245`)
- **Cách tái hiện lỗi:**
  1. Đăng nhập tài khoản `CASHIER` để lấy JWT.
  2. Gọi `DELETE /tables/<table_id>` kèm header `X-Delete-Reason: test`.
  3. **Kết quả thực tế:** Server trả `HTTP 200 {"ok": true}`, bàn ăn bị xóa khỏi sơ đồ quán.
- **Đề xuất phương án sửa:**
  - Thu hồi quyền `tables.write` khỏi `CASHIER`; thay vào đó tách endpoint chuyên biệt `PUT /tables/<id>/status` (chỉ cho phép cập nhật `status` sang `AVAILABLE`/`OCCUPIED` khi không còn đơn mở) gắn quyền `orders.checkout` hoặc `tables.status`.

---

#### 🟠 [BUG-13] Không có cơ chế giới hạn tần suất (Rate Limiting) trên `POST /login` và `POST /public/orders`
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Toàn bộ pipeline của Shelf tại `server.dart` chưa cài đặt bộ giới hạn tốc độ truy cập theo IP / tài khoản cho các API nhạy cảm công khai.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1900-L1952) (`POST /login`, dòng `1900–1952`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3852-L3865) (`POST /public/orders`, dòng `3852–3865`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4428-L4435) (Shelf `Pipeline`, dòng `4428–4435`)
- **Cách tái hiện lỗi:**
  1. Gửi liên tiếp 15–50 request `POST /login` sai mật khẩu vào tài khoản `admin@restaurant.local` trong 1 giây.
  2. **Kết quả thực tế:** Tất cả 15 request đều được băm BCrypt kiểm tra và trả `HTTP 401` (không có `HTTP 429 Too Many Requests`), vừa tạo rủi ro dò mật khẩu vừa gây nghẽn CPU luồng đơn của Dart isolate.
- **Đề xuất phương án sửa:**
  - Bổ sung middleware Sliding-Window / Token-Bucket Rate Limiter theo IP + Email (ví dụ: tối đa `5` lần đăng nhập sai / phút cho `/login`, tối đa `10` đơn / phút / IP cho `/public/orders`, trả về `HTTP 429` kèm `Retry-After`).

---

#### 🟠 [BUG-14] Màn hình POS và API `POST /orders` bỏ qua hoàn toàn kiểm tra tồn kho (`stock_quantity`)
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Khác với luồng khách hàng (`CustomerHomePage` và `POST /public/orders`), cả sự kiện bấm thêm món trên `SaleLayoutPage` lẫn API `POST /orders` trên Backend đều không kiểm tra `products.stock_quantity` hoặc `products.is_available`.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2069-L2141) (`POST /orders`, dòng `2069–2141`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L604-L635) (`_addProductToPosCart`, dòng `604–635`)
- **Cách tái hiện lỗi:**
  1. Tạo mặt hàng có `stock_quantity = 0`.
  2. Trên màn hình POS (`/layout`), bấm 5 lần vào mặt hàng đó → Giỏ hàng vẫn cộng lên `5` phần; hoặc gọi `POST /orders` với `quantity: 50` → Server vẫn trả `HTTP 201`!
- **Đề xuất phương án sửa:**
  - Khóa/cảnh báo món hết hàng (`stock_quantity <= 0` hoặc `is_available == 0`) ngay trên ô chọn món của `SaleLayoutPage` và kiểm tra ràng buộc tồn kho khả dụng trong transaction của `POST /orders`.

---

#### 🟠 [BUG-15] Bấm `Lưu đơn` nhiều lần hoặc gọi thêm món tại bàn sinh ra nhiều mã đơn `POS-xxxx` rời rạc thay vì gộp vào đơn đang mở
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Mỗi lần gọi `POST /orders` (không truyền `checkout_method_id`), Backend luôn thực thi `INSERT INTO orders(...)` tạo một hóa đơn `OPEN` hoàn toàn mới trên cùng `table_id` thay vì gộp các món gọi thêm vào đơn `OPEN` hiện có của bàn (trái ngược với mô tả tại mục 3.2 trong `README.md` và cũng là nguyên nhân dẫn tới lỗi chia tách hóa đơn ở `BUG-09`).
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2140-L2195) (`POST /orders`, dòng `2140–2195`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L655-L710) (`_savePosOrder`, dòng `655–710`)
- **Cách tái hiện lỗi:**
  1. Chọn Bàn 1, thêm 1 món bấm **Lưu đơn**.
  2. Khách tại Bàn 1 gọi thêm 1 món nữa, thu ngân chọn món bấm **Lưu đơn** lần 2 (hoặc vô tình chạm đúp).
  3. **Kết quả thực tế:** Bàn 1 xuất hiện 2 mã đơn độc lập (`POS-9567` và `POS-7713`) trong lịch sử đơn bán và sinh 2 giao dịch thanh toán riêng khi thu tiền.
- **Đề xuất phương án sửa:**
  - Khi bàn đã có đơn `OPEN`, cập nhật gộp (`append`) các dòng `order_items` mới vào đơn `OPEN` hiện hữu và tính lại `subtotal`, `tax_amount`, `discount_amount`, `total_amount` trong cùng transaction (kèm khóa nút chống double-tap phía UI).

---

#### 🟠 [BUG-16] Backend thiếu kiểm tra tính hợp lệ dữ liệu đầu vào trên toàn bộ `crud()` dùng chung và `PUT /settings`
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** Các ràng buộc kiểm tra số âm, chuỗi rỗng, định dạng IP/Email/SĐT, phần trăm thuế `0–100%` hiện mới chỉ được đặt ở `CrudPage` trên Frontend. Ở tầng Backend, hàm `crud()` nhận thẳng JSON từ client đẩy vào câu lệnh `INSERT` / `UPDATE` mà không xác thực miền giá trị; tương tự `PUT /settings` không kiểm tra định dạng `email`, `phone`, `currency`.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1140-L1215) (`POST` và `PUT` bên trong `crud()`, dòng `1140–1215`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3354-L3380) (`PUT /settings`, dòng `3354–3380`)
- **Cách tái hiện lỗi:**
  1. Gọi `POST /tax-rates` với `{"tax_name": "", "tax_percent": -25}` → Trả về `HTTP 201`.
  2. Gọi `POST /products` với `{"product_name": "   ", "price": -50000, "stock_quantity": -20}` → Trả về `HTTP 201`.
  3. Gọi `POST /devices` với `{"device_name": "POS", "ip_address": "999.999.999.999"}` → Trả về `HTTP 201`.
  4. Gọi `PUT /settings` với `{"currency": "INVALID_999", "email": "not-an-email"}` → Trả về `HTTP 200`.
- **Đề xuất phương án sửa:**
  - Bổ sung bộ schema validator phía Backend cho từng thực thể trong `crud()` và `/settings`: bắt buộc trường tên sau `.trim()` không rỗng, `price >= 0`, `extra_price >= 0`, `stock_quantity >= 0`, `0 <= tax_percent <= 100`, `discount_value > 0` (và `<= 100` nếu `PERCENT`), kiểm tra chuẩn IPv4, Email, SĐT và danh sách tiền tệ hợp lệ.

---

#### 🟠 [BUG-17] API tải ảnh `POST /uploads/image` không kiểm tra chữ ký nhị phân (Magic Bytes), cho phép lưu tệp giả mạo chứa mã độc
- **Mức độ nghiêm trọng:** **High**
- **Nguyên nhân lỗi:** `POST /uploads/image` chỉ dựa vào phần mở rộng của chuỗi `filename` do client tự đặt (`.png`, `.jpg`, `.webp`, `.gif`), giải mã Base64 và ghi thẳng ra thư mục công khai `/backups/uploads/` mà không xác minh header nhị phân thực sự của tệp ảnh, đồng thời `GET /public/uploads/<name>` phục vụ tệp ra ngoài mà không gắn `X-Content-Type-Options: nosniff`.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4355-L4425) (`POST /uploads/image` & `GET /public/uploads/<name>`, dòng `4355–4425`)
- **Cách tái hiện lỗi:**
  1. Mã hóa Base64 chuỗi `<script>alert("xss")</script>NOT_AN_IMAGE` và gửi `POST /uploads/image` với `"filename": "malicious.png"`.
  2. **Kết quả thực tế:** Server trả `HTTP 201` và cho phép truy cập công khai tệp chứa mã `<script>` qua `/api/public/uploads/dish_*.png`.
- **Đề xuất phương án sửa:**
  - Kiểm tra **Magic Bytes** thực tế của mảng `bytes` sau khi giải mã Base64 (`89 50 4E 47` cho PNG, `FF D8 FF` cho JPEG, `47 49 46 38` cho GIF, `52 49 46 46....57 45 42 50` cho WebP), từ chối `HTTP 400` nếu không khớp, tự gán đuôi file theo đúng định dạng nhị phân phát hiện được và thêm header `'X-Content-Type-Options': 'nosniff'` khi trả ảnh.

---

### 4.3. Nhóm mức độ MEDIUM (Trung bình)

#### 🟡 [BUG-18] Bộ lọc lịch sử đơn hàng trên màn hình POS dùng sai mã `'VOID'` thay vì `'CANCELLED'`
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Trong CSDL MySQL, cột `orders.status` định nghĩa trạng thái hủy là `'CANCELLED'`, và hàm `_orderStatusMeta` ngay trong `SaleLayoutPage` cũng ánh xạ `'CANCELLED' -> 'Đã hủy'`. Tuy nhiên thanh `ChoiceChip` lọc trạng thái ở tab **Đơn** lại khai báo khóa `'VOID'` cho nhãn `'Đã hủy'`.
- **File và vị trí code liên quan:**
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L3052-L3060) (dòng `3057`: `MapEntry<String, String>('VOID', 'Đã hủy')`)
- **Cách tái hiện lỗi:**
  1. Có ít nhất 1 đơn hàng mang `status = 'CANCELLED'` trong danh sách đơn.
  2. Mở tab **Đơn** trên màn hình POS (`/layout`), bấm chọn chip lọc **Đã hủy**.
  3. **Kết quả thực tế:** Danh sách hiển thị trống `0` đơn dù ở chế độ **Tất cả** vẫn thấy nhãn `Đã hủy`.
- **Đề xuất phương án sửa:**
  - Đổi khóa lọc từ `'VOID'` thành `'CANCELLED'` tại dòng `3057` của `sale_layout_page.dart`.

---

#### 🟡 [BUG-19] Chương trình Giờ vàng luôn giảm giá toàn bộ thực đơn do thiếu kết nối `happy_hour_products` (làm gãy cả bài test `p0_critical_test.dart`)
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Bảng `happy_hour_products` đã được tạo trong DB và hàm `_evaluateHappyHours` ở Backend có truy vấn bảng này (nếu bảng rỗng thì hiểu là áp dụng cho **100% mặt hàng**). Tuy nhiên hệ thống chưa viết API hay giao diện chọn món áp dụng Giờ vàng, còn `HappyHourHelper.evaluateLocal` phía POS cũng không lọc theo danh sách món. Hệ quả là mọi Giờ vàng đang bật đều tự động giảm giá tất cả các món mới tạo — làm bài kiểm thử tích hợp `test/p0_critical_test.dart` bị gãy (`Expected: 110000, Actual: 106700.00`).
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1337-L1401) (`_evaluateHappyHours`, dòng `1337–1401`)
  - [happy_hour_helper.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/happy_hour_helper.dart#L59-L115) (dòng `59–115`)
  - [p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart#L170-L235) (dòng `170–235`)
- **Cách tái hiện lỗi:**
  1. Khi trong bảng `happy_hours` có khung giờ vàng đang hoạt động (ví dụ giảm `3%`), chạy lệnh `docker exec restaurant_backend dart run test/p0_critical_test.dart`.
  2. **Kết quả thực tế:** Bài test tạo sản phẩm mới giá `100.000 đ` + `10% VAT`, kỳ vọng `110.000 đ` nhưng thực nhận `106.700 đ` và dừng lỗi `exit 255`.
- **Đề xuất phương án sửa:**
  - Bổ sung trường chọn danh sách `product_ids` (hoặc tùy chọn *"Áp dụng toàn bộ menu"*) trên API `/happy-hours`, đồng bộ `product_ids` xuống `HappyHourHelper`, và cô lập dữ liệu Giờ vàng trong `p0_critical_test.dart`.

---

#### 🟡 [BUG-20] Thẻ KPI "Sản phẩm" trên Dashboard đếm sai số món đang bán do đọc nhầm cột `is_active`
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Bảng `products` dùng cột `is_available` để đánh dấu món đang mở bán (không có cột `is_active`). Tuy nhiên `DashboardPage` lại viết `final activeProducts = products.where((item) => _asBool(item['is_active'], fallback: true)).length;`. Vì `item['is_active']` luôn là `null`, tham số `fallback: true` luôn kích hoạt và đếm 100% sản phẩm là đang mở bán.
- **File và vị trí code liên quan:**
  - [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart#L134-L138) (dòng `134–138`)
- **Cách tái hiện lỗi:**
  1. Có 2 mặt hàng trong DB đều có `is_available = 0` và `stock_quantity = 0`.
  2. Mở trang **Tổng quan** (`/dashboard`) quan sát thẻ KPI **Sản phẩm**.
  3. **Kết quả thực tế:** Thẻ vẫn hiển thị `2` (`Trên tổng 2 món`) thay vì `0`.
- **Đề xuất phương án sửa:**
  - Đổi điều kiện đếm sang `_asBool(item['is_available'], fallback: true) && (_asInt(item['stock_quantity']) > 0)`.

---

#### 🟡 [BUG-21] Tài khoản Thu ngân (`CASHIER`) vẫn nhìn thấy các mục Quản trị trên Sidebar/Drawer và thiếu Route Guard ở `GoRouter`
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** `AppShell` hiển thị cố định toàn bộ danh sách `menus` trên Sidebar và Drawer mà không lọc theo `AuthStore.permissions` hoặc `AuthStore.role`; đồng thời hàm `redirect` trong `main.dart` chỉ kiểm tra `AuthStore.isLoggedIn()` chứ không kiểm tra quyền truy cập từng đường dẫn.
- **File và vị trí code liên quan:**
  - [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L265-L295) (dòng `265–295`)
  - [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L42-L60) (`redirect` của `GoRouter`, dòng `42–60`)
- **Cách tái hiện lỗi:**
  1. Đăng nhập bằng tài khoản `CASHIER`.
  2. Cuộn thanh menu bên trái xuống nhóm **Quản trị & Hệ thống**.
  3. **Kết quả thực tế:** `CASHIER` vẫn thấy và bấm vào được **Nhân viên** (`/employees`), **Phân quyền (vai trò)** (`/roles`), **Sao lưu / khôi phục** (`/backup`), sau đó nhận màn hình báo lỗi `403 Không đủ quyền truy cập`.
- **Đề xuất phương án sửa:**
  - Ẩn các mục menu mà người dùng hiện tại không có quyền `<segment>.read` (hoặc không phải `ADMIN` đối với `/employees`, `/roles`, `/backup`) trong `AppShell`, đồng thời bổ sung kiểm tra quyền trong `GoRouter.redirect`.

---

#### 🟡 [BUG-22] `CrudPage` vẫn hiển thị đầy đủ nút `Thêm mới`, `Chỉnh sửa`, `Xóa` cho tài khoản chỉ có quyền xem (`*.read`)
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Thuộc tính `readOnly` của `CrudPage` chỉ dựa trên cấu hình tĩnh `_m.cols.every((c) => !c.editable)` trong `menu.dart`, không đối chiếu với `AuthStore.canWrite(_m.endpoint)`.
- **File và vị trí code liên quan:**
  - [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L47) (`bool get readOnly`, dòng `47`)
  - [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart)
- **Cách tái hiện lỗi:**
  1. Đăng nhập tài khoản `CASHIER` (chỉ có `products.read`, không có `products.write`).
  2. Mở trang **Mặt hàng** (`/products`).
  3. **Kết quả thực tế:** Giao diện vẫn hiện nút **Thêm mới** ở góc trên và các nút **Sửa / Xóa** trên từng dòng; thu ngân điền đầy đủ biểu mẫu rồi bấm **Lưu** mới bị báo lỗi `403`.
- **Đề xuất phương án sửa:**
  - Bổ sung hàm `AuthStore.canWrite(String segment)` và cập nhật `bool get readOnly => _m.cols.every((c) => !c.editable) || !AuthStore.canWrite(_m.endpoint);`.

---

#### 🟡 [BUG-23] Các trang báo cáo `/range` thiếu thanh lọc khoảng ngày, `/monthly` thiếu bộ lọc năm và `/orders` không xem được chi tiết món
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Cả 4 trang báo cáo (`/orders`, `/payments`, `/range`, `/monthly`) đều dùng chung widget `CrudPage` ở chế độ chỉ đọc. Mặc dù Backend `GET /reports/range?from=...&to=...` hỗ trợ lọc từ ngày đến ngày và `GET /reports/monthly?year=...` hỗ trợ lọc theo năm, nhưng `CrudPage` không gắn `DateRangeBar` hay bộ chọn Năm nên luôn gọi URL mặc định (30 ngày gần nhất / năm hiện tại), và bảng `/orders` không có hộp thoại mở xem danh sách món (`order_items`) của từng hóa đơn.
- **File và vị trí code liên quan:**
  - [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L365-L445) (khai báo 4 báo cáo, dòng `365–445`)
  - [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L112-L135) (`load()` gọi thẳng `_m.apiPath` cố định, dòng `112–135`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3580-L3635) (`/reports/orders`, `/reports/range`, `/reports/monthly`, dòng `3580–3635`)
- **Cách tái hiện lỗi:**
  1. Mở trang **Tổng kết theo khoảng** (`/range`) hoặc **Tổng kết tháng** (`/monthly`).
  2. **Kết quả thực tế:** Không có bất kỳ ô chọn ngày bắt đầu/kết thúc hay chọn năm nào để tra cứu kỳ kế toán trước.
- **Đề xuất phương án sửa:**
  - Tích hợp `DateRangeBar` cho `/range` (và `/orders`, `/payments`), Dropdown chọn Năm cho `/monthly`, cùng nút xem chi tiết hóa đơn (`order_items`) trên trang `/orders`.

---

#### 🟡 [BUG-24] Khi JWT hết hạn hoặc không hợp lệ (`HTTP 401`), ứng dụng không tự động đăng xuất và chuyển về `/login`
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Trong `Api._check(http.Response r)`, khi nhận mã `r.statusCode == 401`, hàm chỉ ném `ApiException(401, ...)` mà không xóa token hỏng trong `AuthStore` để kích hoạt điều hướng về trang đăng nhập.
- **File và vị trí code liên quan:**
  - [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart#L99-L115) (dòng `99–115`)
- **Cách tái hiện lỗi:**
  1. Lưu một chuỗi token hết hạn vào `AuthStore` rồi mở trang `/dashboard`.
  2. **Kết quả thực tế:** Người dùng bị kẹt ở màn hình báo lỗi thay vì được tự động xóa phiên cũ và chuyển về `/login`.
- **Đề xuất phương án sửa:**
  - Khi nhận `401` từ các endpoint nội bộ (trừ `/login`), gọi `await AuthStore.clear()` và điều hướng `GoRouter` về `/login` kèm thông báo *"Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại"*.

---

#### 🟡 [BUG-25] Tràn khung giao diện (`RenderFlex overflow`) trên Máy tính bảng xoay ngang `960x800` tại trang Nhân viên và Sao lưu
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Từ độ rộng `>= 900px`, `AppShell` hiển thị thanh Sidebar cố định rộng `272px` bên trái, nên vùng nội dung thực tế chỉ còn `960 - 272 = 688px`. Tuy nhiên:
  1. `EmployeesPage` kiểm tra `MediaQuery.sizeOf(context).width` (toàn màn hình `960px`) thay vì chiều rộng khung con `box.maxWidth`, và thanh lọc `Wrap` đặt ô tìm kiếm + dải chip vai trò vượt quá chiều rộng khả dụng của `Card`, gây tràn ngang `78px`.
  2. `BackupPage` chỉ bật chế độ cuộn `SingleChildScrollView` khi `isMobile` (`MediaQuery.width < 680`), còn ở `960x800` lại ép toàn bộ thẻ đầu trang + thẻ tạo sao lưu + thẻ danh sách vào một `Column` cố định gây tràn dọc `19px` ở đáy.
- **File và vị trí code liên quan:**
  - [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart#L338-L343) & [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart#L425-L429) & [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart#L559-L615)
  - [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart#L226) & [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart#L465-L500)
- **Cách tái hiện lỗi:**
  1. Đặt kích thước cửa sổ trình duyệt hoặc Widget Test ở `960 x 800` (`devicePixelRatio = 1.0`).
  2. Mở `/employees` và `/backup`.
  3. **Kết quả thực tế:** Flutter ném ngoại lệ bố cục:
     - `/employees`: `A RenderFlex overflowed by 78 pixels on the right.`
     - `/backup`: `A RenderFlex overflowed by 19 pixels on the bottom.`
- **Đề xuất phương án sửa:**
  - Trong `EmployeesPage` và `BackupPage`, thay toàn bộ `MediaQuery.sizeOf(context).width` bằng `LayoutBuilder` (`box.maxWidth` và `box.maxHeight`); bọc an toàn vùng nội dung của `BackupPage` khi `box.maxHeight < 860` và giới hạn `maxWidth` của các thành phần trong `EmployeesPage` theo `box.maxWidth`.

---

#### 🟡 [BUG-26] Xung đột quy tắc kiểm tra khung Giờ vàng xuyên nửa đêm giữa Frontend và Backend
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Backend (`_isCurrentTimeInRange`) và `HappyHourHelper` đã được thiết kế hỗ trợ khung giờ vắt qua nửa đêm (`endMinutes < startMinutes`, ví dụ quán nhậu/bar chạy khuyến mãi `22:00` → `01:00`). Ngược lại, biểu mẫu `CrudPage` trên Frontend lại kiểm tra cứng `if (endMin <= startMin) return 'Giờ kết thúc phải sau giờ bắt đầu';`.
- **File và vị trí code liên quan:**
  - [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L518-L526) (dòng `518–526`)
  - Đối chiếu logic xuyên đêm tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1325-L1335) (dòng `1325–1335`)
- **Cách tái hiện lỗi:**
  1. Vào trang **Giờ vàng** (`/happy-hours`), bấm **Thêm mới**, nhập giờ bắt đầu `22:00` và giờ kết thúc `01:00`.
  2. **Kết quả thực tế:** Form báo lỗi *"Giờ kết thúc phải sau giờ bắt đầu"*, không cho lưu.
- **Đề xuất phương án sửa:**
  - Trên `CrudPage`, chỉ chặn khi `endMin == startMin` (khung giờ bằng 0 phút), cho phép `endMin < startMin` kèm dòng chú thích nhỏ *"Khung giờ qua ngày hôm sau"*.

---

#### 🟡 [BUG-27] Thiếu nhiều cột cấu hình nghiệp vụ quan trọng trên giao diện Danh mục (`menu.dart`) dù Database và API đã có sẵn
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:** Cấu hình cột `cols` trong `menu.dart` chưa khai báo hết các trường mà Backend `crud()` đã mở cho phép đọc/ghi:
  - **Mặt hàng (`/products`):** Thiếu `is_available` (tạm ngưng bán khi hết nguyên liệu mà không cần xóa món), `product_code` (mã SKU), `low_stock_threshold` (ngưỡng cảnh báo sắp hết hàng).
  - **Mã giảm giá (`/coupons`):** Thiếu `start_date`, `max_uses` (giới hạn tổng lượt dùng), `used_count` (số lượt đã dùng), `is_active` (tạm tắt mã).
  - **Các danh mục Nhóm hàng, Loại thuế, Gia vị, Giờ vàng, Thanh toán, Thiết bị:** Thiếu công tắc bật/tắt `is_active`.
- **File và vị trí code liên quan:**
  - [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L55-L360) (dòng `55–360`)
  - Đối chiếu danh sách cột Backend tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3155-L3248) (dòng `3155–3248`)
- **Cách tái hiện lỗi:**
  1. Mở form Thêm/Sửa tại `/products` hoặc `/coupons`.
  2. **Kết quả thực tế:** Quản lý không thể tạm tắt bán 1 món (`is_available`) hay giới hạn số lượt sử dụng tối đa (`max_uses`) của mã giảm giá trên giao diện.
- **Đề xuất phương án sửa:**
  - Khai báo bổ sung đầy đủ các cột trên vào `menu.dart` với kiểu điều khiển phù hợp (Switch boolean cho `is_available`/`is_active`, ô số cho `max_uses`/`low_stock_threshold`, ô ngày cho `start_date`).

---

#### 🟡 [BUG-28] Loạt điểm nghẽn hiệu suất trên Backend, Database và Polling POS
- **Mức độ nghiêm trọng:** **Medium**
- **Nguyên nhân lỗi:**
  1. **Full Table Scan trên bảng `orders`:** Các truy vấn `/dashboard/summary` và `/reports/range` dùng `WHERE DATE(created_at) BETWEEN ? AND ?`. Việc bọc hàm `DATE()` quanh cột `created_at` làm vô hiệu hóa `INDEX (created_at)` trên MySQL (`EXPLAIN` thực tế trả về `type: ALL, key: NULL`).
  2. **N+1 Queries tại `GET /permissions`:** Lặp qua `37` quyền và chạy `37` câu `SELECT` riêng lẻ (tổng `38` truy vấn mỗi lần tải trang Phân quyền).
  3. **Tràn RAM khi sao lưu DB lớn:** `POST /backups` dùng `Process.run('mysqldump', ...)` giữ toàn bộ nội dung SQL trong chuỗi bộ nhớ `res.stdout` trước khi ghi ra đĩa.
  4. **Polling nặng & Nhân đôi kết nối WebSocket trên POS:** `SaleLayoutPage` vừa tự mở thêm 1 WebSocket riêng trùng với `RealtimeSync`, vừa chạy Timer mỗi `5 giây` gọi `GET /reports/orders` tải tối đa `500` đơn lịch sử về máy trạm.
  5. **Đơn kết nối MySQL tuần tự (`_tail`):** Mọi truy vấn đi qua duy nhất 1 `MySqlConnection` tuần tự hóa toàn cục.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L156-L245) (`class Db` đơn kết nối, dòng `156–245`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3382-L3410) (`GET /permissions` N+1, dòng `3382–3410`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3475-L3499) (`POST /backups` `Process.run`, dòng `3475–3499`)
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3552-L3610) (`DATE(created_at)`, dòng `3552–3610`)
  - [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L177-L265) (mở WS trùng & poll `/reports/orders` 5s/lần, dòng `177–265`)
- **Cách tái hiện lỗi:**
  1. Chạy `EXPLAIN SELECT COUNT(*), SUM(total_amount) FROM orders WHERE status='COMPLETED' AND DATE(created_at) BETWEEN '2026-01-01' AND '2026-12-31'` trên `restaurant_mysql` → Kết quả `type: ALL`, `key: NULL`.
- **Đề xuất phương án sửa:**
  - Thay `DATE(created_at) BETWEEN ? AND ?` bằng `created_at >= '<from> 00:00:00' AND created_at < DATE_ADD('<to>', INTERVAL 1 DAY)` kèm composite index `(status, created_at)`.
  - Gom `GET /permissions` thành 1 câu `LEFT JOIN` duy nhất; đổi `Process.run` ở `/backups` sang `Process.start` pipe thẳng `stdout` vào `file.openWrite()`; trên `SaleLayoutPage` dùng chung `RealtimeSync`, chỉ gọi API đơn đang mở (`GET /orders?status=OPEN`) thay vì tải 500 đơn lịch sử mỗi 5 giây.

---

### 4.4. Nhóm mức độ LOW (Thấp / Nợ kỹ thuật)

#### 🔵 [BUG-29] Lệch tên biến môi trường `--dart-define` giữa mã nguồn (`API_BASE`) và tài liệu hướng dẫn (`API_URL`)
- **Mức độ nghiêm trọng:** **Low**
- **Nguyên nhân lỗi:** `Api._envBase` đọc `String.fromEnvironment('API_BASE')`, nhưng `README.md` lại hướng dẫn lập trình viên chạy lệnh `--dart-define=API_URL=http://10.0.2.2:8082`.
- **File và vị trí code liên quan:**
  - [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart#L8-L10) (dòng `8–10`)
  - [README.md](file:///Users/aigen/Downloads/bai_thu-main/myapp/README.md#L191-L195) (dòng `191–195`)
- **Cách tái hiện lỗi:** Chạy `flutter run --dart-define=API_URL=http://10.0.2.2:8082` → Ứng dụng bỏ qua tham số truyền vào và vẫn gọi về `http://localhost:8082`.
- **Đề xuất phương án sửa:** Cho phép `api.dart` đọc ưu tiên `API_BASE`, nếu rỗng thì fallback sang `String.fromEnvironment('API_URL')`, đồng thời cập nhật `README.md` thống nhất.

---

#### 🔵 [BUG-30] Thư mục gốc chứa khung dự án rỗng/cũ làm lỗi lệnh `dart analyze .` tại root
- **Mức độ nghiêm trọng:** **Low**
- **Nguyên nhân lỗi:** Thư mục gốc `/Users/aigen/Downloads/bai_thu-main` còn giữ `pubspec.yaml` cũ (`sdk: ^3.14.0`, thiếu `mysql1`, `dart_jsonwebtoken`, `shelf_web_socket`) và `docker-compose.yml` dùng MS SQL Server 2022. Khi chạy `dart analyze .` từ thư mục gốc, trình phân tích dùng `pubspec.yaml` gốc để quét xuyên vào `myapp/backend/bin/server.dart` và báo lỗi thiếu thư viện (`exit code 1`).
- **File và vị trí code liên quan:**
  - [pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/pubspec.yaml)
  - [docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/docker-compose.yml)
- **Cách tái hiện lỗi:** Chạy `dart analyze .` tại `/Users/aigen/Downloads/bai_thu-main` → Báo hàng loạt lỗi `Target of URI doesn't exist: 'package:mysql1/mysql1.dart'`.
- **Đề xuất phương án sửa:** Dọn dẹp các tệp khung dự án cũ không dùng ở thư mục gốc (hoặc cấu hình `analysis_options.yaml` loại trừ `myapp/**`).

---

#### 🔵 [BUG-31] Tệp sao lưu dữ liệu `.sql` (kể cả bản dump PostgreSQL cũ có chứa email/hash cá nhân) đang nằm trong kho Git và context build Frontend
- **Mức độ nghiêm trọng:** **Low** (về vận hành nội bộ, nhưng tiềm ẩn rủi ro lộ dữ liệu nếu đẩy lên kho công khai)
- **Nguyên nhân lỗi:** Tệp `myapp/frontend/backup.sql` (dump PostgreSQL từ một dự án cũ khác) và các tệp `.sql` trong `myapp/backups/` không được loại trừ hoàn toàn khỏi Git và `.dockerignore`.
- **File và vị trí code liên quan:**
  - [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql)
  - [.gitignore](file:///Users/aigen/Downloads/bai_thu-main/myapp/.gitignore)
- **Cách tái hiện lỗi:** Kiểm tra `myapp/frontend/backup.sql` thấy dữ liệu bảng và tài khoản của dự án cũ nằm ngay trong thư mục mã nguồn Frontend.
- **Đề xuất phương án sửa:** Xóa `myapp/frontend/backup.sql`, thêm `*.sql` và `backups/` vào `.gitignore` và `.dockerignore`.

---

#### 🔵 [BUG-32] Cảnh báo phân tích tĩnh (`81 info` trên Backend & Frontend) do phụ thuộc thư viện thừa và cú pháp cũ
- **Mức độ nghiêm trọng:** **Low**
- **Nguyên nhân lỗi:**
  1. Trên Backend (`myapp/backend`), thuộc tính `r.fields` của `mysql1` đã bị đánh dấu deprecated (`3` cảnh báo).
  2. Trên Frontend (`myapp/frontend`), `pubspec.yaml` khai báo gói `material_ui: ^1.1.0` không sử dụng nhưng gây ra `37` cảnh báo deprecated `flutter/material.dart` trên Flutter `3.50.1`, cùng `40` cảnh báo `unnecessary_underscores` (`__`, `___`) và `1` cảnh báo `use_null_aware_elements`.
- **File và vị trí code liên quan:**
  - [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L202) (dòng `202`, `211`, `280`)
  - [pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.yaml)
  - [app_page_header.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_page_header.dart#L40)
- **Cách tái hiện lỗi:** Chạy `cd myapp/backend && dart analyze` (`3 issues`) và `cd myapp/frontend && flutter analyze` (`78 issues`).
- **Đề xuất phương án sửa:** Gỡ bỏ gói thừa `material_ui` khỏi `myapp/frontend/pubspec.yaml`, chuẩn hóa `_` trong tham số callback không dùng để đạt chuẩn `0 issues` sạch tuyệt đối.

---

## 5. Lộ trình đề xuất khắc phục tổng thể

Để đảm bảo an toàn tuyệt đối cho hệ thống đang chạy và không gây hồi quy (regression), quá trình sửa lỗi nên được thực hiện theo **4 chặng kiểm soát chặt chẽ**:

1. **Chặng 1 — Khắc phục ngay nhóm CRITICAL (`BUG-01`, `BUG-02`, `BUG-03`, `BUG-05`):**
   - Gọi `initDatabase(db)` + `seed(db)` sau khi nạp SQL trong `POST /backups/restore`.
   - Bổ sung tính thuế VAT (`tax_percent`) đầy đủ vào `_PosCartLine` và hộp thoại thu tiền trên `SaleLayoutPage`.
   - Sửa định tuyến WebSocket `location = /api/ws` trong `nginx.conf`.
   - Đưa `MANAGER` về kiểm tra quyền thực tế trong `role_permissions` và khóa `/roles` chỉ cho `ADMIN` (chặn xóa 3 vai trò gốc).
2. **Chặng 2 — Khắc phục nhóm Bảo mật, RBAC, Tồn kho & Thanh toán (`BUG-04`, `BUG-06` → `BUG-17`):**
   - Kiểm tra `users.is_active` và vai trò động trong middleware `auth()`; xác thực JWT cho WebSocket `/ws`; thêm Rate Limiter cho `/login` và `/public/orders`; kiểm tra Magic Bytes cho `/uploads/image`; bắt `FormatException` trả `400` toàn cục.
   - Bổ sung `PUT /employees/<id>` (Khóa/Mở khóa/Sửa nhân viên) và công tắc đóng/mở cửa quán `is_open` thật.
   - Đồng bộ kiểm soát tồn kho khả dụng trên cả khách đặt món và POS; tách giỏ nháp `_posCart` theo từng `table_id`; gộp món gọi thêm vào đơn `OPEN` của bàn hoặc thanh toán bàn nguyên tử trong 1 transaction.
3. **Chặng 3 — Khắc phục Giao diện, Báo cáo, Responsive & Hiệu năng (`BUG-18` → `BUG-28`):**
   - Sửa lọc `'CANCELLED'`, KPI `is_available`, tự động đăng xuất khi `401`, ẩn menu/nút theo quyền thực tế của `CASHIER`, thêm bộ lọc ngày/năm cho `/range` & `/monthly`, mở khóa Giờ vàng xuyên đêm, bổ sung các cột thiếu trong `menu.dart`, xử lý tràn khung `960x800` trên `/employees` & `/backup`, và tối ưu Index SQL + giảm polling.
4. **Chặng 4 — Làm sạch nợ kỹ thuật & Chạy kiểm thử hồi quy toàn diện (`BUG-29` → `BUG-32`):**
   - Đồng bộ `API_BASE`/`API_URL`, dọn file thừa/warning phân tích tĩnh, build lại các container Docker và chạy lại toàn bộ bộ test (`p0_critical_test.dart`, `widget_test.dart`, `responsive_audit_test.dart`, `qa_backend_suite.dart`, `qa_frontend_suite_test.dart`) đạt 100% PASS.

---

## 6. Những chức năng chưa thể kiểm tra và lý do

Tuân thủ nguyên tắc *"Không kết luận một chức năng hoạt động tốt nếu chưa có bằng chứng kiểm tra"*, dưới đây là danh sách các chức năng/môi trường chưa thể kiểm thử E2E thực tế kèm lý do kỹ thuật xác đáng:

| STT | Chức năng / Hạng mục | Lý do chưa thể kiểm tra thực tế |
|---|---|---|
| **1** | **Mở ca / Đóng ca & Đối soát tiền mặt trên Giao diện (`work_sessions`)** | Backend đã có API `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` (đã kiểm chứng tầng API hoạt động), nhưng **Frontend chưa được xây dựng bất kỳ màn hình hay hộp thoại Mở/Đóng ca nào** (`0%` UI gọi tới `/sessions/*`). |
| **2** | **Đặt bàn trước (`RESERVATION`) trên Giao diện Thực khách** | Backend `POST /public/orders` có nhánh xử lý `order_type: 'RESERVATION'` (đã test API sinh mã `KH-DB-xxxx` thành công), nhưng **giao diện `CustomerHomePage` đang truyền cứng `orderType: 'DINE_IN'`**, chưa có biểu mẫu chọn giờ hẹn hay nút Đặt bàn trước trên UI. |
| **3** | **Chọn Gia vị / Topping có phụ thu (`spices`, `product_spices`) khi bán hàng** | Mới chỉ có trang CRUD danh mục `/spices`. Hệ thống **chưa có API/UI gắn gia vị vào mặt hàng** (`product_spices` luôn trống), giao diện Khách hàng và POS chưa có ô chọn gia vị, và Backend tạo đơn chưa có logic cộng `extra_price`. |
| **4** | **Hủy đơn hàng (`CANCELLED`), Hủy/Trả từng món (`order_item_voids`), Hoàn tiền (`refunds`) và Luồng Bếp (KDS `CONFIRMED` → `PREPARING` → `SERVED`)** | Mới chỉ khởi tạo bảng trong CSDL MySQL; **cả Backend API lẫn Frontend POS đều chưa viết chức năng** hủy đơn, hủy món lẻ đã lưu, hoàn tiền hay màn hình bếp chuyển trạng thái món. |
| **5** | **In hóa đơn nhiệt (ESC/POS) & Kết nối phần cứng tại mục Thiết bị (`/devices`)** | Module `/devices` hiện chỉ lưu danh sách tên và địa chỉ IP vào bảng `devices`, **chưa có mã nguồn kết nối socket máy in mạng LAN/Bluetooth hay sinh mẫu in hóa đơn**, đồng thời môi trường kiểm thử không gắn máy in nhiệt vật lý. |
| **6** | **Nhật ký hoạt động (`activity_logs`) & Thẻ kho chi tiết (`inventory_transactions`) trên Giao diện** | Backend có ghi dữ liệu vào bảng `activity_logs` và `inventory_transactions` khi phát sinh giao dịch, nhưng **chưa xây dựng API đọc dữ liệu và màn hình tra cứu** cho Quản trị viên. |
| **7** | **Biên dịch & Kiểm thử thực tế trên Android Emulator / Thiết bị Android** | Thư mục `myapp/frontend/` **không tồn tại thư mục nền tảng `android/`** (chỉ có `ios/`, `macos/`, `web/`, `windows/`), nên không thể build APK hoặc chạy kiểm thử trên Android. |
| **8** | **Kiểm thử chọn ảnh gốc từ máy trên Windows & Thiết bị iOS vật lý** | Môi trường kiểm thử hiện tại chạy trên **macOS** (không thể biên dịch bản thực thi native Windows `.exe`), đồng thời plugin nội bộ `MethodChannel('app.pos/local_image_picker')` mới chỉ cài đặt mã Swift cho iOS/macOS, trên Windows/Android đang dùng bản `local_image_picker_stub.dart` ném `MissingPluginException`. |

---

## 7. Kết luận & Đánh giá tổng thể chất lượng phần mềm (Giai đoạn 4)

### 7.1. Xếp hạng chất lượng theo từng trụ cột kỹ thuật

| Trụ cột đánh giá | Điểm / Mức độ trưởng thành | Nhận định chuyên môn (Senior QA + Fullstack) |
|---|---|---|
| **1. Giao diện & Trải nghiệm (UI/UX & Responsive)** | **7.0 / 10** *(Khá)* | Thiết kế đồng bộ theo Design System riêng (`AppTheme`, `DesignTokens`), trạng thái rỗng/lỗi rõ ràng, hoạt động tốt trên Điện thoại (`320px–430px`) và Desktop (`1280px+`). Điểm trừ nằm ở lỗi tràn khung `RenderFlex overflow` ở màn hình Tablet ngang `960x800` (`BUG-25`), lộ nút/menu quản trị cho Thu ngân (`BUG-21`, `BUG-22`) và mất bộ lọc ngày/năm trên báo cáo (`BUG-23`). |
| **2. Nghiệp vụ cốt lõi (Business Logic & POS)** | **4.5 / 10** *(Rủi ro cao)* | Luồng Thực khách đặt món tại bàn (`/customer`) và Thùng rác xóa mềm (`/void-reasons`) được xây dựng tốt, chặt chẽ. Ngược lại, **luồng Bán hàng tại quầy POS (`/layout`) đang mang nhiều lỗi sai lệch số liệu trực tiếp**: thiếu tiền thuế VAT trên màn hình thu ngân (`BUG-02`), rò rỉ giỏ hàng giữa các bàn (`BUG-07`), gãy thanh toán khi áp mã giảm giá cho bàn nhiều đơn (`BUG-09`), bán lố tồn kho (`BUG-06`, `BUG-14`) và nhân bản đơn mở (`BUG-15`). |
| **3. API, Backend & Kiến trúc tích hợp** | **5.5 / 10** *(Trung bình yếu)* | Đã dùng Prepared Statement chống SQL Injection và khóa `FOR UPDATE` chống đặt trùng bàn / thanh toán trùng đơn rất tốt. Tuy nhiên, hàm `crud()` thiếu kiểm tra dữ liệu đầu vào (`BUG-16`), `POST /login` trả `500` khi JSON lỗi (`BUG-08`), WebSocket trên Docker Web bị đứt hoàn toàn do cấu hình Nginx (`BUG-03`), và còn nhiều tính năng chỉ mới dừng ở tầng DB/API chưa nối lên UI. |
| **4. Cơ sở dữ liệu & An toàn sao lưu (Database)** | **5.0 / 10** *(Rủi ro sập khi khôi phục)* | Khả năng tự phục hồi kết nối MySQL rất nhanh (`4.9ms` sau lệnh `KILL`), gỡ khóa ngoại `SET NULL` khi xóa vĩnh viễn bảo toàn lịch sử doanh thu tốt. Tuy nhiên, lỗi không chạy lại `initDatabase()` sau khi khôi phục sao lưu (`BUG-01`) là lỗi chặn đứng vận hành (**Showstopper**) làm hỏng toàn bộ hệ thống ngay khi Restore. |
| **5. Bảo mật & Phân quyền (Security & RBAC)** | **4.5 / 10** *(Chưa đạt chuẩn Production)* | Đã băm mật khẩu BCrypt, khóa tự đăng ký `/register` và chặn Path Traversal. Tuy nhiên còn 5 lỗ hổng lớn: tài khoản bị khóa vẫn dùng được JWT 7 ngày (`BUG-04`), `MANAGER` vượt rào xóa cứng được bảng `/roles` (`BUG-05`), `CASHIER` xóa được bàn ăn (`BUG-12`), WebSocket lộ sự kiện nội bộ không cần đăng nhập (`BUG-11`), thiếu Rate Limiting (`BUG-13`) và upload file không kiểm tra Magic Bytes (`BUG-17`). |
| **6. Hiệu suất & Khả năng chịu tải (Performance)** | **6.0 / 10** *(Đáp ứng quy mô nhỏ)* | Phù hợp cho quy mô 1 quán nhỏ (vài chục bàn), nhưng sẽ nghẽn khi dữ liệu đơn hàng tăng cao do Full Table Scan `DATE(created_at)`, N+1 query ở `/permissions`, đọc toàn bộ dump SQL vào RAM và POS tải lại 500 đơn lịch sử mỗi 5 giây (`BUG-28`). |

### 7.2. Đánh giá sẵn sàng triển khai thực tế (Production Readiness Verdict)
> **KẾT LUẬN CHUNG:** Phần mềm hiện đạt mức **Beta / Staging (khoảng `5.4 / 10`) — CHƯA ĐỦ ĐIỀU KIỆN ĐƯA VÀO VẬN HÀNH THƯƠNG MẠI (NO-GO FOR PRODUCTION)** cho đến khi khắc phục dứt điểm tối thiểu **4 lỗi `Critical`** và **13 lỗi `High`**.

Đặc biệt, toàn bộ **32 lỗi đã phát hiện** đều có thể khắc phục triệt để **mà KHÔNG cần thay đổi Database Schema hiện hữu** (ví dụ: bảng `store_settings` đã là cấu trúc cặp khóa `setting_key` / `setting_value` sẵn sàng lưu `is_open`; bảng `deleted_records`, `role_permissions`, `orders`, `products`, `happy_hour_products` đều đã có đủ cột), **KHÔNG cần thay đổi kiến trúc tổng thể** (Flutter + Nginx + Dart Shelf + MySQL) và **KHÔNG xóa bỏ bất kỳ chức năng nào hiện có**.

