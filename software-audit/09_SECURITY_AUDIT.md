# 09_SECURITY_AUDIT — KIỂM TOÁN BẢO MẬT TOÀN HỆ THỐNG, XÁC THỰC & PHÂN QUYỀN (GIAI ĐOẠN 9)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 9 (Đánh giá 17 hạng mục bảo mật Frontend/Nginx/Docker/Backend/MySQL, chi tiết 16 phát hiện `SEC-01..SEC-16`, kịch bản kiểm thử Authentication `AUTH-01..12` và Authorization RBAC).

---

<!-- Nguồn thành phần 1/3: SECURITY_AUDIT.md -->

# SECURITY AUDIT — BÁO CÁO KIỂM TOÁN BẢO MẬT TOÀN HỆ THỐNG (GIAI ĐOẠN 9)

> [!IMPORTANT]
> Báo cáo này đánh giá toàn diện bảo mật **Frontend (`APP-01`, `APP-02`)**, **Hạ tầng Nginx/Docker**, **Backend API (`APP-03`)** và **MySQL Database (`DB-01`)** trên toàn bộ **17 hạng mục bảo mật yêu cầu**. Toàn bộ kiểm thử được thực hiện an toàn, chỉ đọc và kiểm tra ranh giới hợp lệ trong môi trường nội bộ (`0` biến đổi dữ liệu MySQL, `0` chỉnh sửa mã nguồn).

---

## 1. Tổng quan Đánh giá 17 Hạng mục Bảo mật

| # | Hạng mục Kiểm toán | Trạng thái | Tóm tắt Kết luận Thực tế |
| :---: | :--- | :---: | :--- |
| 1 | **Authentication (Xác thực)** | **PARTIAL** | Dùng `BCrypt` + `JWT HS256` kèm kiểm tra `users.is_active` trực tiếp từ DB mỗi request; nhưng mật khẩu chỉ yêu cầu `>= 6` ký tự và không thu hồi được JWT khi đăng xuất. |
| 2 | **Authorization (Phân quyền)** | **PARTIAL** | Chống giả mạo claim `role` trong JWT rất tốt (tra lại `user_roles` từ DB); nhưng các API bán hàng/thanh toán (`/orders`, `/checkout`, `/tables/<id>/status`) bỏ qua bảng `role_permissions` và `/sessions/*` thiếu kiểm tra quyền. |
| 3 | **JWT & Quản lý Phiên** | **HIGH RISK** | Thời hạn JWT dài (`7 ngày`) không có refresh/blacklist; truyền JWT trên query URL `/api/ws?token=...` làm lộ token vào access log; lưu JWT trong `localStorage` không có CSP bảo vệ. |
| 4 | **Phân quyền Admin / Manager / Staff / Customer** | **PARTIAL** | Phân tách tốt `ADMIN` vs `MANAGER` trên `/employees`, `/backups`, `/permissions`, `/settings`; nhưng `CASHIER` được cấp mặc định quyền tải toàn bộ danh bạ `customers` và `contacts` không giới hạn trang. |
| 5 | **Truy cập URL Trái phép** | **PARTIAL** | `GoRouter` của Admin chặn chuyển hướng tốt, nhưng hàm `canAccessPathSync` có lỗi coi `role` rỗng `""` tương đương `ADMIN` ở tầng UI; cổng Customer `:8084` proxy lộ toàn bộ đường dẫn `/api/*` của Admin. |
| 6 | **API Không Xác thực** | **PASS** | Danh sách trắng `public/` trong middleware `auth(db)` chặt chẽ; `/register` tự khóa `403` ngay sau khi hệ thống có tài khoản đầu tiên. |
| 7 | **SQL Injection** | **LOW RISK** | `100%` tham số người dùng dùng dấu hỏi `?` parameterized; chỉ còn rủi ro tiềm ẩn ghép chuỗi tên bảng/cột đọc từ bảng `deleted_records` tại `/void-reasons/<id>`. |
| 8 | **XSS (Cross-Site Scripting)** | **LOW–MED** | React & Flutter không dùng `dangerouslySetInnerHTML` / `innerHTML` (`0` sink nguy hiểm); tuy nhiên thiếu `Content-Security-Policy` và chưa lọc scheme `javascript:` cho `culinary_events.cta_link`. |
| 9 | **CSRF** | **LOW RISK** | Dùng header `Authorization: Bearer` & `X-Client-Token` (không dùng Cookie tự động); tuy nhiên `Access-Control-Allow-Origin: *` cho phép trang ngoài gọi các API `POST /public/*` không xác thực. |
| 10 | **CORS & Security Headers** | **HIGH RISK** | Mở cứng `Access-Control-Allow-Origin: *`; cả 2 cổng HTML `:8083` và `:8084` thiếu `CSP`, `X-Frame-Options` (Clickjacking), `HSTS`, `Referrer-Policy` và lộ phiên bản `nginx/1.31.10`. |
| 11 | **Password Hashing** | **PASS** | Băm bằng `BCrypt.gensalt()` (cost mặc định `10`, muối ngẫu nhiên mỗi tài khoản), không trả `password_hash` ra API. |
| 12 | **Lộ Thông tin Nhạy cảm** | **CRITICAL** | **4 file dump `.sql` chứa hash mật khẩu, SĐT/Email khách hàng và `client_token` đang bị theo dõi trong Git (`git ls-files`)**; nhiều API trả thẳng chuỗi ngoại lệ `$e` nội bộ; `myapp/.env` đặt quyền `0644`. |
| 13 | **Kiểm tra Dữ liệu Đầu vào** | **PARTIAL** | Có `_validateCrudPayload`, nhưng `readJson()` không giới hạn kích thước body ở tầng Dart (dễ bị DoS RAM nếu gọi trực tiếp), thiếu validate `status` enum của `contacts` và `category_id` của `products`. |
| 14 | **Upload File** | **PARTIAL** | Kiểm tra tốt magic bytes (`PNG`/`JPEG`/`GIF`/`WebP` — chặn SVG XSS), giới hạn `5MB`, đổi tên ngẫu nhiên và gắn `nosniff`; nhưng chưa xóa siêu dữ liệu EXIF và thiếu rate-limit chống làm đầy ổ đĩa. |
| 15 | **Rate Limiting** | **HIGH RISK** | Hàm `_clientIpOf` tin tưởng tuyệt đối header `X-Real-IP` / `X-Forwarded-For` nên có thể bị vượt qua nếu gọi trực tiếp Backend; bộ đếm chỉ lưu trên RAM và thiếu rate-limit trên API tra cứu mã đặt bàn. |
| 16 | **Brute Force** | **MEDIUM** | `/login` có giới hạn 10 lần/60s theo `IP + email`, nhưng không có cơ chế khóa tạm tài khoản toàn cục sau nhiều lần thử sai phân tán và cho phép mật khẩu yếu `6` ký tự. |
| 17 | **Kiểm soát Dữ liệu Khách hàng (PII / IDOR)** | **MEDIUM** | Chặn tốt thiết bị lạ (`403`) qua `X-Client-Token` / SĐT; nhưng `GET /public/reservations/<code>` phân biệt `404` vs `403` không có rate-limit (dò được mã `RSV-xxxxxx`) và khớp `endsWith` 8 số cuối SĐT. |

---

## 2. Danh mục Chi tiết 16 Phát hiện Bảo mật, Bằng chứng & Hướng Khắc phục (`SEC-01` → `SEC-16`)

### 2.1. Nhóm Mức độ Nghiêm trọng Cao & Chí mạng (`Critical` / `High`)

#### `SEC-01` [Critical] — Lộ Dữ liệu Sao lưu Database (`.sql`) và Thư mục `node_modules` trong Lịch sử Git
- **Bằng chứng:** Kiểm tra chỉ mục Git (`git ls-files`) xác nhận **4 tệp sao lưu SQL** đang được theo dõi trực tiếp trong kho mã:
  - [restaurant_2026-12-05T06-36-33-993975Z.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/backups/restaurant_2026-12-05T06-36-33-993975Z.sql) (cùng 2 bản ngày `02/12` và `03/12`): Chứa bảng `users` (email & `password_hash`), `customers` (họ tên, SĐT, email), `orders` (kèm khóa bí mật `client_token`) và `activity_logs`.
  - [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql#L73): Bản dump PostgreSQL cũ chứa email thật và chuỗi băm SHA-256 không muối.
  - Mặc dù [.gitignore](file:///Users/aigen/Downloads/bai_thu-main/.gitignore#L51-L53) đã thêm `*.sql`, Git vẫn tiếp tục theo dõi các tệp đã được `git add` trước đó. Ngoài ra tệp `myapp/.env` trên máy chủ đang có quyền đọc công khai `0644` (`rw-r--r--`).
- **Hướng khắc phục:**
  1. Gỡ toàn bộ tệp `.sql` và `node_modules` khỏi chỉ mục Git (`git rm --cached`) và xoay vòng (rotate) mật khẩu tài khoản quản trị cùng `JWT_SECRET` trước khi đẩy lên kho lưu trữ chung.
  2. Thu hẹp quyền tệp `myapp/.env` về `chmod 600 myapp/.env` và bổ sung `.env*` vào `.gitignore` gốc.

#### `SEC-02` [High] — Lộ Toàn bộ Bề mặt Admin API qua Reverse Proxy của Cổng Công khai Customer Website (`:8084`)
- **Bằng chứng:** Trong [docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml#L50-L84), Backend đã được cô lập an toàn trên loopback `127.0.0.1:8082:8080`, nhưng `customer-web` mở ra toàn mạng `8084:80` (`0.0.0.0:8084`). Trong [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L26-L33), khối `location ^~ /api/ { proxy_pass http://backend:8080/; }` chuyển tiếp **mọi đường dẫn** vào Backend. Kiểm thử thực tế `GET http://127.0.0.1:8084/api/employees` trả về phản hồi JSON `401` trực tiếp từ Backend Admin!
- **Hướng khắc phục:** Tại [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L26), sửa `location ^~ /api/` thành chỉ cho phép `location ^~ /api/public/ { proxy_pass http://backend:8080/public/; }` và trả `return 404;` cho mọi đường dẫn `/api/*` khác trên cổng khách hàng.

#### `SEC-03` [High] — Vòng đời JWT 7 Ngày Không Thể Thu hồi khi Đăng xuất & Lộ JWT qua URL WebSocket Log
- **Bằng chứng:**
  1. `POST /login` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2482)) cấp JWT hạn `7 ngày` không có `jti` và Backend không có endpoint `/logout`. Kiểm thử thực tế xác nhận JWT sau khi đăng xuất trên UI vẫn gọi `GET /api/dashboard/summary` trả `200 OK`.
  2. Khi kết nối Realtime POS, Flutter truyền JWT trực tiếp trên URL `/api/ws?token=<jwt>` ([frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L9-L18) & `logRequests()` tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5896)), làm ghi nguyên văn Bearer JWT vào log truy cập của Nginx và stdout của Docker.
  3. Cấu hình [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L20-L42) cho phép rơi về khóa cứng công khai khi `APP_ENV != 'production'` và chỉ yêu cầu độ dài tối thiểu `16` ký tự trên production.
- **Hướng khắc phục:**
  1. Giảm hạn Access Token xuống `15–60 phút`, bổ sung mã phiên `jti` hoặc cột `token_version` trong bảng `users` + endpoint `POST /logout` để thu hồi phiên tức thì.
  2. Với WebSocket `/ws`, đổi sang cơ chế cấp **One-Time Ticket ngắn hạn (`30 giây`)** qua `POST /ws-ticket` hoặc gửi JWT trong gói tin xác thực đầu tiên sau khi mở kết nối, đồng thời tắt log query token trên Nginx.
  3. Bắt buộc `JWT_SECRET >= 32 bytes` ngẫu nhiên mật mã ở mọi môi trường, xóa bỏ hoàn toàn khóa mặc định cứng trong mã nguồn.

#### `SEC-04` [High] — Vượt rào Ma trận Phân quyền Động (`role_permissions`) trên các API Bán hàng, Thanh toán & Ca làm việc
- **Bằng chứng:**
  - `POST /orders` ([#L2530](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2530)), `POST /orders/<id>/checkout` ([#L2985](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2985)), `POST /tables/<id>/checkout` ([#L3035](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3035)) và `PUT /tables/<id>/status` ([#L3478](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3478)) kiểm tra cứng tên vai trò `ADMIN | MANAGER | CASHIER` thay vì tra bảng `role_permissions` (`orders.checkout`, `tables.write`).
  - `/sessions/current`, `/sessions/open`, `/sessions/close` ([#L2228-L2332](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2228-L2332)) không có bất kỳ bước kiểm tra phân quyền nào.
- **Hướng khắc phục:** Thay thế toàn bộ kiểm tra tên role cứng bằng `await hasPermission(r, db, 'orders.checkout')` / `canWrite(r, db, 'tables')` đồng nhất trên toàn bộ route handlers.

#### `SEC-05` [High] — Thiếu HTTP Security Headers (Clickjacking, CSP) & Cấu hình CORS Mở Rộng Toàn Cục (`*`)
- **Bằng chứng:** Kiểm tra HTTP response headers trực tiếp trên `http://127.0.0.1:8084/` và `http://127.0.0.1:8083/` xác nhận:
  - `Content-Security-Policy: null`, `X-Frame-Options: null`, `X-Content-Type-Options: null`, `Referrer-Policy: null`, `Permissions-Policy: null`, và lộ `Server: nginx/1.31.10`.
  - Backend [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L405) đặt cứng `'Access-Control-Allow-Origin': '*'`.
- **Hướng khắc phục:**
  1. Thêm `server_tokens off;`, `add_header X-Frame-Options "DENY" always;`, `add_header X-Content-Type-Options "nosniff" always;`, `add_header Referrer-Policy "strict-origin-when-cross-origin" always;` và `Content-Security-Policy` vào cả hai tệp `nginx.conf`.
  2. Giới hạn `Access-Control-Allow-Origin` theo danh sách biến môi trường `ALLOWED_ORIGINS` (ví dụ chỉ cho phép origin của Customer Web và Admin Dashboard).

#### `SEC-06` [High] — Cơ chế Rate Limiting Tin tưởng Header `X-Real-IP` Dễ Giả mạo & Lưu trữ Đơn luồng trên RAM
- **Bằng chứng:** Hàm `_clientIpOf` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L91-L101)) đọc ưu tiên `req.headers['x-real-ip']` và `x-forwarded-for` mà không xác minh request có đi qua Trusted Proxy IP hay không. Khi gọi trực tiếp tới Backend (hoặc qua proxy cấu hình sai), client có thể thay đổi header này để làm mới khóa bucket không giới hạn; ngoài ra `_rateLimitBuckets` bị xóa sạch mỗi khi restart container.
- **Hướng khắc phục:** Chỉ chấp nhận `X-Real-IP` khi `connInfo.remoteAddress` thuộc dải mạng nội bộ của container Nginx reverse proxy, đồng thời bổ sung khóa giới hạn theo tài khoản (`email`) độc lập với IP cho `/login` và áp dụng `limit_req_zone` ngay tại tầng Nginx.

---

### 2.2. Nhóm Mức độ Trung bình & Thấp (`Medium` / `Low`)

| Mã | Mức độ | Hạng mục | Bằng chứng Mã nguồn / Hệ thống | Hướng Khắc phục Phòng thủ |
| :---: | :---: | :--- | :--- | :--- |
| **`SEC-07`** | **Medium** | **Container chạy quyền `root`** | `docker exec restaurant_backend id` trả về `uid=0(root) gid=0(root)`; [backend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile) chạy `dart run` thay vì binary biên dịch AOT. | Biên dịch `dart compile exe bin/server.dart -o /app/server` sang multi-stage image tối giản và chạy dưới tài khoản non-root (`USER appuser`). |
| **`SEC-08`** | **Medium** | **Dò mã đặt bàn & Thiếu Rate-limit Tra cứu Khách hàng** | `GET /public/reservations/<code>` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1456-L1493)) không có rate-limit, trả `404` khi mã không tồn tại vs `403` khi mã tồn tại, và chấp nhận `storedPhone.endsWith(reqPhone)` (8 số cuối). | Áp dụng rate-limit nghiêm ngặt theo IP + mã phiếu, dùng mã đặt bàn ngẫu nhiên độ entropy cao (`>= 8–10` ký tự chữ+số), so khớp chính xác toàn bộ SĐT chuẩn hóa và trả thông báo đồng nhất khi sai mã/SĐT. |
| **`SEC-09`** | **Medium** | **Quyền truy cập PII Khách hàng quá rộng cho Thu ngân** | `CASHIER` được cấp mặc định `customers.read` & `contacts.read` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1168), [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L202)); `GET /customers` không giới hạn `LIMIT` trả toàn bộ danh bạ một lần. | Thu hẹp `CASHIER` chỉ được tìm khách theo SĐT chính xác khi tích điểm tại POS (có phân trang `LIMIT 20`) và chuyển `contacts.read` cho `MANAGER`/`ADMIN`. |
| **`SEC-10`** | **Medium** | **Rò rỉ Ngoại lệ Nội bộ (`$e` / `stderr`) ra Phản hồi API** | `crud()` ([#L1556, #L1622](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1556)), `/backups` ([#L4806, #L4848](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4806)) trả trực tiếp chuỗi lỗi MySQL/CLI `stderr` cho client; `GET /settings` văng lỗi `500` chưa bắt. | Ghi chi tiết lỗi kỹ thuật ra server log nội bộ và chỉ trả thông điệp lỗi chuẩn hóa thân thiện cho client; bọc middleware bắt lỗi JSON toàn cục ở ngoài cùng. |
| **`SEC-11`** | **Medium** | **Không giới hạn kích thước JSON Body ở tầng Dart (`DoS RAM`)** | `readJson(Request r)` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L420-L423)) gọi `await r.readAsString()` đọc toàn bộ stream vào bộ nhớ trước khi kiểm tra dung lượng `5MB`. | Kiểm tra `Content-Length` và đọc stream theo chunk có ngưỡng cắt cứng (`<= 7MB` cho `/uploads/image` và `<= 256KB` cho các API JSON thông thường). |
| **`SEC-12`** | **Medium** | **Ghép chuỗi Tên Bảng/Cột từ DB tại Thùng rác Xóa mềm** | `POST /void-reasons/<id>/restore` ([#L3969](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3969)) và `DELETE /void-reasons/<id>` ([#L4158](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4158)) ghép `$tableName` và `$pkCol` đọc từ bảng `deleted_records`. | Không tin tưởng cột `table_name`/`pk_col` lưu trong DB; ánh xạ `entity_path` sang hằng số `(tableName, pkCol)` cố định trong mã nguồn Dart. |
| **`SEC-13`** | **Low** | **Lỗi Fallback Quyền UI khi `role` rỗng trong `AuthStore`** | [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L62) viết `if (r.isEmpty || r == 'ADMIN') return true;` mở khóa menu UI nếu `role` trong `SharedPreferences` bị rỗng *(Backend vẫn chặn `401`/`403` an toàn)*. | Sửa điều kiện thành `if (r == 'ADMIN') return true; if (r.isEmpty) return false;` theo nguyên tắc Fail-Closed. |
| **`SEC-14`** | **Low** | **Chính sách độ dài mật khẩu yếu (`>= 6` ký tự)** | `/employees` ([#L4404](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4404)) và `/register` chỉ yêu cầu mật khẩu từ `6` ký tự trở lên, không kiểm tra độ phức tạp. | Nâng yêu cầu mật khẩu nhân viên tối thiểu `8–10` ký tự kết hợp chữ hoa, chữ thường và chữ số. |
| **`SEC-15`** | **Low** | **Chưa kiểm tra giao thức URL trên `culinary_events.cta_link`** | `_validateCrudPayload` chưa chặn scheme `javascript:` hoặc `data:` khi lưu `cta_link` và `image_url`. | Chỉ chấp nhận đường dẫn nội bộ bắt đầu bằng `/` hoặc URL `https://` hợp lệ trong `_validateCrudPayload`. |
| **`SEC-16`** | **Low** | **Ảnh tải lên giữ nguyên siêu dữ liệu EXIF & Thiếu Rate-limit Upload** | `POST /uploads/image` ([#L5846](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5846)) ghi nguyên mảng byte gốc ra đĩa (có thể chứa tọa độ GPS EXIF) và không giới hạn số lần tải lên mỗi phút. | Bổ sung rate-limit upload cho nhân viên và tái mã hóa/lược bỏ metadata EXIF trước khi lưu tệp công khai. |


---

<!-- Nguồn thành phần 2/3: AUTHENTICATION_TESTS.md -->

# AUTHENTICATION TESTS — BÁO CÁO KIỂM THỬ CƠ CHẾ XÁC THỰC & PHIÊN (GIAI ĐOẠN 9)

> [!IMPORTANT]
> Báo cáo này ghi lại kết quả kiểm toán mã nguồn và kiểm thử xác thực an toàn (không phá hoại, không tấn công vét cạn) đối với cả hai cơ chế xác thực của hệ thống: **Staff JWT Authentication (`APP-02` ↔ `APP-03`)** và **Customer Device/Phone Verification (`APP-01` ↔ `APP-03`)**.

---

## 1. Kiến trúc Xác thực Hiện tại

1. **Nhân sự & Quản trị viên (`APP-02` Admin & POS Dashboard):**
   - Đăng nhập qua `POST /login` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2424-L2502)) bằng `email` + `password`.
   - Mật khẩu đối chiếu qua `BCrypt.checkpw()`; khi hợp lệ sẽ ký **Stateless JWT (`HS256`, hạn `7 ngày`)** chứa payload `{"id": "<user_id>", "role": "<role_name>", "iat": ..., "exp": ...}`.
   - Trên mỗi request tới đường dẫn không thuộc danh sách công khai, middleware `auth(db)` ([#L1314-L1332](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1314-L1332)) gọi `_resolveActiveUser(req, db)` ([#L1336-L1369](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1336-L1369)) vừa xác minh chữ ký/hạn JWT vừa truy vấn trực tiếp bảng `users` (`is_active = 1`) và `user_roles` từ MySQL.
2. **Thực khách (`APP-01` Customer Website):**
   - Không dùng tài khoản mật khẩu; trình duyệt tự sinh mã định danh thiết bị ngẫu nhiên lưu tại `localStorage` và gửi qua header `X-Client-Token` ([api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts)), kết hợp đối chiếu Số điện thoại đăng ký khi tra cứu/hủy lịch đặt bàn.

---

## 2. Kết quả Kiểm thử Trực tiếp Các Kịch bản Xác thực (`Authentication Test Matrix`)

| Mã Test | Kịch bản Kiểm thử Xác thực | Đầu vào / Điều kiện Kiểm thử | Mong đợi | Thực tế (`HTTP`) | Đánh giá |
| :---: | :--- | :--- | :---: | :---: | :---: |
| **AUTH-01** | Đăng nhập hợp lệ (`POST /login`) | Email & mật khẩu `ADMIN` hợp lệ | `200` + JWT + `permissions` | `200 OK` (`95ms`, `44` quyền, không lộ `password_hash`) | **PASS** |
| **AUTH-02** | Sai mật khẩu (`POST /login`) | Email đúng, mật khẩu sai | `401` thông báo chung | `401` `{"error":"Sai email hoặc mật khẩu"}` (`98.8ms` — đồng đều thời gian BCrypt) | **PASS** |
| **AUTH-03** | Sai email không tồn tại (`POST /login`) | Email không có trong DB | `401` thông báo chung | `401` `{"error":"Sai email hoặc mật khẩu"}` *(Lưu ý: phản hồi nhanh hơn ~`2ms` vì bỏ qua `BCrypt.checkpw` -> chênh lệch timing nhỏ)* | **PARTIAL** |
| **AUTH-04** | Tự đăng ký tài khoản trái phép (`POST /register`) | Gửi payload đăng ký sau khi DB đã có Admin | `403 Forbidden` | `403` `{"error":"Hệ thống đã được khởi tạo..."}` | **PASS** |
| **AUTH-05** | Truy cập API nội bộ không gửi Token | `GET /me`, `/products`, `/employees`, `POST /orders` không có header `Authorization` | `401 Unauthorized` | `401` JSON đồng nhất trên toàn bộ endpoints | **PASS** |
| **AUTH-06** | Tấn công hạ cấp thuật toán JWT `alg: "none"` | Header JWT `{"alg":"none","typ":"JWT"}` không chữ ký gửi tới `GET /me` | `401 Unauthorized` | **`401 Unauthorized`** (`dart_jsonwebtoken` từ chối hoàn toàn token không chữ ký) | **PASS** |
| **AUTH-07** | Token giả mạo chữ ký (`Forged Signature`) | JWT ký bằng khóa bí mật sai gửi tới `GET /products` | `401 Unauthorized` | **`401 Unauthorized`** | **PASS** |
| **AUTH-08** | Token đã hết hạn (`Expired JWT`) | JWT ký đúng khóa bí mật nhưng `exp < now` gửi tới `GET /me` & `/products` | `401 Unauthorized` | **`401 Unauthorized`** | **PASS** |
| **AUTH-09** | Sai định dạng Header `Authorization` | Gửi thẳng chuỗi `<jwt>` không có tiền tố `Bearer ` | `401 Unauthorized` | **`401 Unauthorized`** (`server.dart:1291` bắt buộc `startsWith('Bearer ')`) | **PASS** |
| **AUTH-10** | Token của nhân viên không tồn tại / đã bị khóa | JWT còn hạn nhưng `id = 999999` (không có hoặc `is_active = 0` trong `users`) | `401 Unauthorized` | **`401 Unauthorized`** (chặn tức thì nhờ `_resolveActiveUser` kiểm tra DB) | **PASS** |
| **AUTH-11** | Kết nối WebSocket POS `/ws` không có JWT | Bắt tay `Upgrade: websocket` tới `:8083/api/ws` không kèm `?token=` | `401 Unauthorized` | **`401 Unauthorized`** (`0.8ms`) | **PASS** |
| **AUTH-12** | **Sử dụng lại JWT sau khi Đăng xuất (`Logout`)** | Bấm Đăng xuất trên UI (`AuthStore.clear()`) rồi gửi lại JWT cũ tới `GET /dashboard/summary` | Token phải bị từ chối `401` | **`200 OK` (!)** — Server vẫn chấp nhận JWT cũ suốt 7 ngày | **FAIL (`SEC-03`)** |

---

## 3. Đánh giá Chuyên sâu Mật khẩu, Khóa Bí mật & Chống Brute Force

### 3.1. Password Hashing & Chính sách Mật khẩu
- **Thuật toán băm (`ĐẠT`):** Sử dụng `BCrypt.hashpw(password, BCrypt.gensalt())` tại cả 3 điểm ghi mật khẩu (`/register` `#L2390`, `seed()` `#L1246`, `/employees` `#L4409, #L4524`). Cột `password_hash` không bao giờ được chọn trong `GET /employees` hay `GET /me`.
- **Cơ chế nâng cấp mật khẩu cũ (`Cần lưu ý`):** Tại `POST /login` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2446-L2460)), nếu chuỗi `storedHash` trong DB không bắt đầu bằng `'$2'`, code sẽ so sánh chuỗi thuần `storedHash == pw` và tự băm lại sang BCrypt. Dù tiện cho dữ liệu di cư cũ, nên gỡ bỏ nhánh so sánh plaintext này để tránh rủi ro nếu ai đó chèn nhầm chuỗi không phải BCrypt vào DB.
- **Độ mạnh mật khẩu & Timing Side-Channel:**
  - Mật khẩu hiện chỉ kiểm tra `password.length >= 6` (`SEC-14`).
  - Khi email không tồn tại, `POST /login` trả `401` trong `~1.5ms`, còn khi email tồn tại nhưng sai mật khẩu mất `~95–100ms` (thời gian tính BCrypt). Kẻ tấn công đo thời gian phản hồi có thể suy đoán email nhân viên nào có tồn tại trong hệ thống (**Hướng khắc phục:** chạy một lệnh `BCrypt.checkpw` giả với dummy hash khi không tìm thấy email).

### 3.2. Bảo vệ Khóa Ký JWT & Rủi ro Lưu trữ Token
- **Môi trường hiện hành:** Tệp `myapp/.env` đang cấu hình `JWT_SECRET` riêng dài `41` ký tự (tốt), nhưng `APP_ENV=development`. Nếu triển khai sang máy chủ mới mà thiếu tệp `.env`, `docker-compose.yml` và `server.dart` sẽ tự chạy với khóa mặc định công khai thay vì dừng khởi động!
- **Lưu trữ phía Client & Lộ qua Log:**
  - Trên Flutter Web, `SharedPreferences` lưu JWT dưới dạng văn bản thuần tại `window.localStorage['flutter.token']`. Kết hợp việc thiếu `Content-Security-Policy` trên cổng `:8083`, nếu xuất hiện lỗ hổng XSS thì token có thể bị đọc ra.
  - Việc đính kèm `?token=<jwt>` trên URL WebSocket `/api/ws` làm lộ JWT trong lịch sử log của Reverse Proxy (`SEC-03`).

### 3.3. Chống Vét cạn Mật khẩu (Brute Force & Rate Limiting)
- `POST /login` giới hạn **10 lần thử thất bại / 60 giây** trên tổ hợp khóa `login:$clientIp:$email` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2426-L2435)) và xóa bộ đếm khi đăng nhập đúng (`_clearRateLimit`).
- **Điểm yếu cần vá (`SEC-06`):** Do `_clientIpOf` tin tưởng header `X-Real-IP` từ request, nếu kẻ tấn công gửi request kèm `X-Real-IP` ngẫu nhiên tới cổng Backend (hoặc tấn công phân tán từ nhiều IP vào cùng 1 `email`), bộ đếm `login:$clientIp:$email` luôn bằng `1` và không bao giờ kích hoạt `429 Too Many Requests`! Cần bổ sung thêm một ngưỡng giới hạn riêng theo `login_email:$email` (ví dụ tối đa `20` lần sai/5 phút bất kể từ bao nhiêu IP).


---

<!-- Nguồn thành phần 3/3: AUTHORIZATION_TESTS.md -->

# AUTHORIZATION TESTS — BÁO CÁO KIỂM THỬ PHÂN QUYỀN & KIỂM SOÁT TRUY CẬP (GIAI ĐOẠN 9)

> [!IMPORTANT]
> Báo cáo này đối chiếu và kiểm thử thực tế toàn bộ cơ chế phân quyền trên cả **Giao diện (`GoRouter` & `AuthStore`)** lẫn **Backend API (`role_permissions`, `isAdmin`, `X-Client-Token`)** đối với các nhóm người dùng: **Khách vãng lai (`Anonymous`)**, **Thực khách (`Customer`)**, **Thu ngân / Nhân viên (`CASHIER`)**, **Quản lý (`MANAGER`)**, **Quản trị viên (`ADMIN`)** và **Vai trò Tùy chỉnh (`Custom Role`)**.

---

## 1. Kiểm thử Điều hướng Giao diện & Truy cập URL Trái phép (Frontend Route Guards)

### 1.1. Customer Website (`APP-01 — http://localhost:8084`)
- Toàn bộ 5 route của Customer Website (`/`, `/menu`, `/reservation`, `/about`, `/contact`) là trang công khai cho thực khách; URL không tồn tại được xử lý an toàn.
- **Phát hiện lỗ hổng lộ API Quản trị qua Proxy cổng `:8084` (`SEC-02`):** Mặc dù giao diện React không có màn hình Admin, cấu hình Nginx [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L26) lại mở đường ống `/api/*` trỏ thẳng vào toàn bộ Backend (`GET http://localhost:8084/api/employees` chạm tới tầng xác thực Admin thay vì bị chặn `404` ngay tại biên Nginx của cổng công khai).

### 1.2. Admin & POS Dashboard (`APP-02 — http://localhost:8083`)
Kiểm tra bộ điều hướng `GoRouter.redirect` tại [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L28-L49) và [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L56-L103):

| Tình huống Truy cập URL Trực tiếp trên Trình duyệt | Hành vi Thực tế của `GoRouter` | Đánh giá |
| :--- | :--- | :---: |
| Chưa đăng nhập gõ thẳng `/dashboard`, `/employees`, `/backup`, `/layout` | Bị đẩy ngay về `/login` (`!loggedIn && !isPublic -> '/login'`). | **PASS** |
| Đã đăng nhập gõ lại `/login` hoặc `/register` | Tự chuyển về `/dashboard` (nếu có `dashboard.read`) hoặc `/layout` (POS). | **PASS** |
| Tài khoản `MANAGER` hoặc `CASHIER` gõ thẳng `/employees`, `/roles`, `/backup` | `canAccessPathSync` trả `false` (`#L63-L65`) → bị đẩy về `/layout`! | **PASS** |
| Tài khoản `CASHIER` (không có `settings.read`) gõ thẳng `/store-settings` | `_permissionPrefixForPath('/store-settings')` ánh xạ sang `'settings'` → kiểm tra `settings.read`/`write` trả `false` → bị đẩy về `/layout`. | **PASS** |
| **Biến `role` trong `SharedPreferences` bị rỗng `""` (lỗi lưu trữ / chỉnh sửa storage cục bộ)** | `if (r.isEmpty || r == 'ADMIN') return true;` (`#L62`, `#L96`) → **Giao diện mở khóa toàn bộ menu như Admin** *(nhưng khi gọi API thì Backend chặn `401`/`403`)*! | **FAIL UI (`SEC-13`)** |
| **Admin vừa thu hồi quyền `products.write` của `MANAGER` đang online** | `MANAGER` vẫn thấy nút *Thêm/Sửa/Xóa* trên UI do `permissions` chỉ lưu tĩnh lúc đăng nhập; khi bấm Lưu mới bị Backend trả lỗi `403`! | **PARTIAL** |

---

## 2. Ma trận Kiểm thử Phân quyền Thực tế trên Backend API (`Anonymous` vs `MANAGER` vs `ADMIN`)

Kiểm thử trực tiếp trên container đang chạy với tài khoản thực tế `user_id = 2` (`MANAGER`) và `user_id = 1` (`ADMIN`) — `0` tác động ghi vào Database ([stage9_security_results.json](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/scratch/stage9_security_results.json#L139-L214)):

| Endpoint & Phương thức | Quy tắc Bảo vệ trong Code | Không Token (`Anon`) | `MANAGER` (`uid=2`) | `ADMIN` (`uid=1`) | Kết luận |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `GET /dashboard/summary` | `canRead('dashboard')` | `401` | `200 OK` | `200 OK` | **PASS** |
| `GET /products` | `canRead('products')` | `401` | `200 OK` | `200 OK` | **PASS** |
| `GET /reservations` | `canRead('reservations')` | `401` | `200 OK` | `200 OK` | **PASS** |
| `GET /contacts` | `canRead('contacts')` | `401` | `200 OK` | `200 OK` | **PASS** |
| `GET /void-reasons` | `canRead('void-reasons')` | `401` | `200 OK` | `200 OK` | **PASS** |
| `GET /permissions` | `canRead('permissions')` *(chỉ `ADMIN`)* | `401` | **`403 Forbidden`** | `200 OK` | **PASS** |
| `GET /employees` | `isAdmin(r)` (`HIGH-05`) | `401` | **`403 Forbidden`** | `200 OK` | **PASS** |
| `POST /employees` *(body rỗng)* | `isAdmin(r)` | `401` | **`403 Forbidden`** | `400` *(Qua bước quyền)* | **PASS** |
| `GET /backups` | `isAdmin(r)` (`HIGH-05`) | `401` | **`403 Forbidden`** | `200 OK` | **PASS** |
| `PUT /settings` *(body `{}`)* | `isAdmin(r)` (`HIGH-05`) | `401` | **`403 Forbidden`** | `200 OK` *(No-op)* | **PASS** |
| `POST /orders` *(body `{}`)* | Hardcoded `ADMIN\|MANAGER\|CASHIER` | `401` | `400` *(Được phép)* | `400` *(Được phép)* | **BYPASS `role_permissions` (`SEC-04`)** |

---

## 3. Kiểm thử Chống Leo Thang Đặc Quyền (Privilege Escalation Tests)

1. **Giả mạo Claim `role: "ADMIN"` trong Payload JWT của `MANAGER` (`AUTHZ-ESC-01` — `PASS`):**
   - **Thử nghiệm:** Tạo một token ký hợp lệ cho `id: 2` (tài khoản `MANAGER` trong DB) nhưng sửa trường payload thành `"role": "ADMIN"`, sau đó gọi `GET /employees`.
   - **Kết quả thực tế:** Máy chủ trả về **`403 Forbidden`**!
   - **Lý do bảo vệ thành công:** Hàm `_resolveActiveUser` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1336-L1369)) **không tin tưởng trường `role` trong JWT** mà luôn truy vấn trực tiếp `SELECT ... COALESCE(r.role_name, 'CASHIER') AS db_role FROM users u LEFT JOIN user_roles ...` và ghi đè lại `r.context['user']['role'] = dbRole`!
2. **Tự khóa hoặc Tự hạ quyền Quản trị viên Duy nhất (`AUTHZ-ESC-02` — `PASS`):**
   - Trong `PUT /employees/<id>` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4453-L4485)), Backend kiểm tra chặn Admin tự khóa chính mình (`targetId == callerId && isActive == false`) hoặc hạ quyền tài khoản `ADMIN` hoạt động cuối cùng của hệ thống.
3. **3 Lỗ hổng Phân quyền Cấp Nghiệp vụ Cần Khắc phục (`SEC-04`):**
   - **Bypass thu hồi quyền POS:** `POST /orders`, `POST /orders/<id>/checkout`, `POST /tables/<id>/checkout`, `PUT /tables/<id>/status` bỏ qua hoàn toàn bảng `role_permissions` (chỉ so sánh chuỗi tên role).
   - **Thiếu kiểm tra quyền trên Ca thu ngân:** `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` cho phép bất kỳ user nào có JWT hợp lệ gọi tới mà không kiểm tra `hasPermission`.
   - **Đứt gãy Vai trò Tùy chỉnh (`Custom Roles`):** Dù `ADMIN` tạo được vai trò mới (ví dụ `KITCHEN_STAFF` hoặc `HOSTESS`) qua `POST /roles`, API `POST/PUT /employees` lại khóa cứng danh sách `['ADMIN', 'MANAGER', 'CASHIER']` khiến không thể phân công nhân sự vào vai trò mới.

---

## 4. Kiểm soát Quyền Truy cập Dữ liệu Khách hàng (Customer Data Isolation / IDOR / PII)

| Kịch bản Bảo vệ Dữ liệu Thực khách | Cơ chế Bảo vệ Hiện tại | Kết quả Kiểm thử Thực tế | Đánh giá & Khuyến nghị |
| :--- | :--- | :--- | :--- |
| **Khách A cố xem hóa đơn `POS-RSV-420639` của Khách B (`GET /public/orders/<id>`)** | So khớp chính xác `X-Client-Token` với `orders.client_token`. | **`403 Forbidden`** (`"Mã đơn này thuộc về khách hàng khác..."`). | **Chặt chẽ chống IDOR** *(nhưng cần sao chép `client_token` khi chuyển từ phiếu đặt bàn sang đơn POS để chính chủ xem được)*. |
| **Khách A cố xem phiếu đặt bàn `RSV-531075` của Khách B (`GET /public/reservations/<code>`)** | Yêu cầu khớp `X-Client-Token` hoặc khớp SĐT (`?phone=`). | Không SĐT → **`403`**; đúng SĐT chủ phiếu → **`200`** (đã xóa trường `client_token` khỏi JSON trả về). | **Cần gia cố (`SEC-08`):** Bổ sung rate-limit chống dò mã `RSV-xxxxxx`, không phân biệt `404`/`403` cho khách chưa xác thực và bỏ khớp `endsWith` 8 số. |
| **Khách A cố hủy phiếu đặt bàn `RSV-531075` của Khách B (`POST /public/reservations/<code>/cancel`)** | Yêu cầu khớp `X-Client-Token` hoặc khớp toàn bộ dãy số SĐT (`storedPhone == reqPhone`). | Gửi SĐT sai `0900000000` → **`403 Forbidden`**. | **PASS** *(Cần thêm rate-limit tương tự bước tra cứu)*. |
| **Rò rỉ thông tin nhạy cảm qua kênh WebSocket Công khai (`/public/ws`)** | Tách riêng `_publicClients` và `_posClients`; `notifyPublic` chỉ gửi tín hiệu loại sự kiện (`MENU_UPDATED`, `TABLES_UPDATED`) hoặc mã phiếu tối giản. | Không phát tán họ tên, SĐT, doanh thu hay nội dung liên hệ của khách lên `/public/ws`. | **PASS** |
| **Nhân viên `CASHIER` tải hàng loạt danh bạ PII Khách hàng (`GET /customers`, `GET /contacts`)** | `CASHIER` được seed sẵn `customers.read` và `contacts.read`; API trả toàn bộ bảng không giới hạn `LIMIT`. | Bất kỳ thu ngân nào cũng tải được `100%` SĐT/Email khách hàng và tin nhắn VIP trong 1 request. | **Cần thu hẹp (`SEC-09`):** Chỉ cho `CASHIER` tra cứu khách lẻ theo SĐT có phân trang và giới hạn hộp thư VIP cho `MANAGER`/`ADMIN`. |


---
