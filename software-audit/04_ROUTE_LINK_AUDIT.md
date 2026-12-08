# 04_ROUTE_LINK_AUDIT — KIỂM TOÁN HỆ THỐNG ĐỊNH TUYẾN, ĐIỀU HƯỚNG & LIÊN KẾT (GIAI ĐOẠN 4)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 4 (Kiểm kê Route trên cả 2 Frontend, bản đồ ánh xạ 91 hạng mục liên kết nội/ngoại = 129 điểm nhấn link cá thể, đánh giá 12 thành phần điều hướng và báo cáo 9 nhóm lỗi định tuyến). **Ghi chú đối chiếu (`DISC-03`):** Con số `88` route handlers ở bảng tổng quan GĐ 4 là số nhóm đăng ký handler; khi bóc tách đầy đủ từng cặp `(HTTP Method + Path)` của `16` bộ `crud()` ở Giai đoạn 6 thì tổng số API chính xác là **`120` Endpoints**.

---

<!-- Nguồn thành phần 1/4: ROUTE_INVENTORY.md -->

# ROUTE INVENTORY — KIỂM KÊ TOÀN BỘ HỆ THỐNG ĐỊNH TUYẾN (AUDIT GIAI ĐOẠN 4)

- **Ngày kiểm toán:** `2026-12-07`
- **Chế độ kiểm toán:** **Read-Only 100%** (Đối chiếu trực tiếp mã nguồn router, cấu hình Nginx, cơ sở dữ liệu MySQL và kiểm tra phản hồi HTTP thực tế; không chỉnh sửa mã nguồn hay dữ liệu).
- **Kiến trúc định tuyến toàn hệ thống:**
  1. **APP-01 — Customer Website (`http://localhost:8084`):** Sử dụng `react-router-dom` v7 (`BrowserRouter`, clean URL `/...`) trong [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L69-L76), phục vụ qua Nginx SPA fallback (`try_files $uri $uri/ /index.html`) tại [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L50-L52).
  2. **APP-02 — Admin & POS Dashboard (`http://localhost:8083`):** Sử dụng `go_router` v14.8.1 (mặc định Hash URL `/#/...` trên Flutter Web) trong [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L26-L116) kết hợp danh mục động [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L25-L274) và bộ lọc quyền [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L56-L88).
  3. **APP-03 — Shared Backend API (`http://127.0.0.1:8082` / nội bộ `backend:8080`):** Sử dụng `shelf_router` trong [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) và [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart), được cả hai Nginx reverse-proxy qua tiền tố `/api/`.

---

## 1. Tổng Quan Thống Kê Định Tuyến Toàn Dự Án

| Hạng mục định tuyến | APP-01: Customer Website (`:8084`) | APP-02: Admin & POS Dashboard (`:8083`) | Nginx & Shared Backend (`:8082`) |
|---|:---:|:---:|:---:|
| **Route hiển thị trang thực tế** | `5` (`/`, `/menu`, `/reservation`, `/about`, `/contact`) | `28` (`1` công khai `/login` + `27` nội bộ trong `ShellRoute`) | — |
| **Route chỉ làm nhiệm vụ Redirect (không có UI riêng)** | `1` (`*` → `/`) | `3` (`/`, `/register`, và nhánh ảo `/customer` trong `redirect`) | — |
| **Chế độ xem toàn cục không có Route URL riêng** | `3` (`DishDetailModal`, `CartDrawer`, `CurtainMenu`) | `1` (`_buildLayoutEditorBody` chế độ *Bố trí nút bán* trong `/layout`) | — |
| **Trang / Nhánh UI có code nhưng KHÔNG có Route truy cập** | `0` | `3` (`LandingPage`, `CustomerHomePage`, `LoginPage(registerMode: true)`) | — |
| **Tổng Endpoint REST + WebSocket trên Backend** | — | — | `88` route handlers (`12` Public + `76` Staff/Admin CRUD & RPC) |

---

## 2. Danh Mục Route Trên APP-01: Customer Website (`http://localhost:8084`)

Định nghĩa tại [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L69-L76) và bọc bởi [main.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/main.tsx):

| Mã Route | Đường dẫn (URL) | Query Params Hỗ Trợ | Component / File Giao Diện | Cơ Chế Tải | Quyền Truy Cập | HTTP Status (Nginx) | Trạng Thái Kiểm Toán |
|---|---|---|---|---|---|:---:|---|
| **CW-R01** | `/` | Không | `HomePage` ([HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx)) | Eager | Công khai (Mọi người dùng) | `200 text/html` | `PASS` |
| **CW-R02** | `/menu` | Không *(lọc bằng React state)* | `MenuPage` ([MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx)) | `React.lazy` | Công khai | `200 text/html` | `PASS` |
| **CW-R03** | `/reservation` | `?area=<id>`, `?time=<HH:MM>`, `?occasion=<text>` *(tham số `?with_preorder=1` có truyền nhưng chưa đọc)* | `ReservationPage` ([ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx)) | `React.lazy` | Công khai | `200 text/html` | `PASS` *(lưu ý query param khi đã mount)* |
| **CW-R04** | `/about` | Không | `AboutPage` ([AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx)) | `React.lazy` | Công khai | `200 text/html` | `PASS` |
| **CW-R05** | `/contact` | `?subject=<text>` | `ContactPage` ([ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx)) | `React.lazy` | Công khai | `200 text/html` | `PASS` |
| **CW-R06** | `*` *(Mọi URL lạ)* | Bất kỳ | `<Navigate to="/" replace />` ([App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L75)) | Redirect tức thì | Công khai | `200 text/html` → SPA chuyển về `/` | **Soft-404 Redirect** *(Không có trang 404 riêng)* |

> [!NOTE]
> **Các giao diện mở bằng State (Không gắn URL riêng trên APP-01):**
> - **Chi tiết món ăn (`DishDetailModal`):** Mở qua `openDishDetail(productId)` trong [StoreContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/StoreContext.tsx) — không sinh URL dạng `/menu/:id` nên không thể chia sẻ link trực tiếp tới từng món ăn.
> - **Khay chọn món & Theo dõi đơn tại bàn (`CartDrawer`):** Mở qua `openCart()` trong [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx) — không có route `/cart` hay `/checkout` độc lập.

---

## 3. Danh Mục Route Trên APP-02: Admin & POS Dashboard (`http://localhost:8083`)

Định nghĩa tại [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L26-L116) và sinh tự động từ [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L25-L274):

### 3.1. Nhóm Route Cấp Cao Nhất (Ngoài `AppShell`)

| Mã Route | GoRouter Path (Web Hash URL) | Khai Báo Trong `routes` | File Giao Diện | Quyền / Điều Kiện Guard (`main.dart#L28-L49`) | Kết Quả Thực Tế | Trạng Thái |
|---|---|---|---|---|---|---|
| **AD-R01** | `/` (`/#/`) | `GoRoute(path: '/', redirect: => '/login')` (`#L51-L54`) | *Không có builder* | Chưa đăng nhập → `/login`; Đã đăng nhập → `/dashboard` (nếu có `dashboard.read`) hoặc `/layout` (`#L33-L35`) | Route-level `redirect` ở dòng `53` bị che khuất hoàn toàn bởi top-level `redirect` ở dòng `33` | **Route không có UI (Pure Redirect)** |
| **AD-R02** | `/login` (`/#/login`) | `GoRoute(path: '/login')` (`#L55-L58`) | [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart) | Công khai khi chưa đăng nhập; Đã đăng nhập → tự đẩy về `/dashboard` hoặc `/layout` (`#L39-L41`) | Mở màn hình đăng nhập nội bộ | `PASS` |
| **AD-R03** | `/register` (`/#/register`) | `GoRoute(path: '/register', redirect: => '/login')` (`#L59-L62`) | *Không có builder* | Có nằm trong `_publicPaths` (`#L24`), nhưng vừa khớp route thì bị ép `redirect` cứng về `/login` (`#L61`) | Khóa hoàn toàn khả năng mở `LoginPage(registerMode: true)` | **Route không có UI / Chặn nhánh Đăng ký** |
| **AD-R04** | `/customer` (`/#/customer`) *(Ảo)* | *Không có `GoRoute`*, chỉ bắt trong `redirect` (`#L33`) | *Không có builder* | Chưa đăng nhập → `/login`; Đã đăng nhập → `/dashboard` hoặc `/layout` | Di tích lịch sử từ kiến trúc cũ để tránh văng lỗi khi vào `/#/customer` | **Virtual Redirect (Legacy)** |

### 3.2. Nhóm 27 Route Nghiệp Vụ & Quản Trị Bên Trong `ShellRoute` (`AppShell`)

Mọi route dưới đây yêu cầu `AuthStore.isLoggedIn() == true` (nếu chưa đăng nhập sẽ tự động chuyển về `/#/login`):

| Mã Route | Path (`/#/...`) | Tên Trang | Loại Khai Báo | File UI Đích | Mã Quyền Kiểm Tra (`AuthStore.canAccessPathSync`) | Vai Trò Mặc Định Được Phép (Từ MySQL) | API Chính | Trạng Thái Route |
|---|---|---|---|---|---|---|---|---|
| **AD-R05** | `/dashboard` | Tổng quan kinh doanh | Tường minh (`#L66`) | [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart) | `dashboard.read` | `ADMIN`, `MANAGER`, `CASHIER` | `GET /dashboard/summary` | `PASS` |
| **AD-R06** | `/layout` | Màn hình bán POS | Tường minh (`#L86`) | [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart) | Luôn trả `true` cho mọi NV đã đăng nhập (`auth_store.dart#L66`) | `ADMIN`, `MANAGER`, `CASHIER`, Custom Role | `GET /layout`, `/tables`, `/products`, `/orders` | `PASS` |
| **AD-R07** | `/reservations` | Quản lý đặt bàn | Tường minh (`#L70`) | [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart) | `reservations.read` \| `reservations.write` | `ADMIN`, `MANAGER`, `CASHIER` | `GET/POST/PUT /reservations` | `PASS` |
| **AD-R08** | `/tables` | Quản lý bàn | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `tables.read` \| `tables.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/tables` | `PASS` |
| **AD-R09** | `/areas` | Khu vực | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `areas.read` \| `areas.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/areas` | `PASS` |
| **AD-R10** | `/orders` | Đơn bán | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `orders.read` \| `orders.checkout` | `ADMIN`, `MANAGER`, `CASHIER` | `GET /reports/orders` | `PASS` |
| **AD-R11** | `/payments` | Lịch sử thanh toán | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `payments.read` | `ADMIN`, `MANAGER`, `CASHIER` | `GET /reports/payments` | `PASS` |
| **AD-R12** | `/products` | Mặt hàng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `products.read` \| `products.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/products` | `PASS` |
| **AD-R13** | `/categories` | Nhóm hàng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `categories.read` \| `categories.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/categories` | `PASS` |
| **AD-R14** | `/tax-rates` | Loại thuế | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `tax-rates.read` \| `tax-rates.write` | `ADMIN`, `MANAGER` | `/tax-rates` | `PASS` |
| **AD-R15** | `/spices` | Gia vị | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `spices.read` \| `spices.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/spices` | `PASS` |
| **AD-R16** | `/item-notes` | Ghi chú món ăn | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `item-notes.read` \| `item-notes.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/item-notes` | `PASS` |
| **AD-R17** | `/happy-hours` | Giờ vàng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `happy-hours.read` \| `happy-hours.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/happy-hours` | `PASS` |
| **AD-R18** | `/customers` | Khách hàng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `customers.read` \| `customers.write` | `ADMIN`, `MANAGER`, `CASHIER` | `/customers` | `PASS` |
| **AD-R19** | `/coupons` | Mã giảm giá | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `coupons.read` \| `coupons.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/coupons` | `PASS` |
| **AD-R20** | `/events` | Ưu đãi & Sự kiện | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `events.read` \| `events.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/events` | `PASS` |
| **AD-R21** | `/reviews` | Đánh giá khách hàng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `reviews.read` \| `reviews.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/reviews` | `PASS` |
| **AD-R22** | `/contacts` | Hộp thư liên hệ | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `contacts.read` \| `contacts.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/contacts` | **Lỗi Form Sửa** *(xem `[UI-BUG-02]`)* |
| **AD-R23** | `/employees` | Nhân viên | Tường minh (`#L90`) | [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart) | Khóa cứng chỉ `ADMIN` (`auth_store.dart#L63-L65`) | Chỉ `ADMIN` | `/employees` | `PASS` |
| **AD-R24** | `/roles` | Phân quyền (vai trò) | Tường minh (`#L78`) | [roles_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/roles_page.dart) | Khóa cứng chỉ `ADMIN` (`auth_store.dart#L63-L65`) | Chỉ `ADMIN` | `/permissions`, `/roles` | `PASS` |
| **AD-R25** | `/range` | Tổng kết theo khoảng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `range.read` | `ADMIN`, `MANAGER` | `GET /reports/range` | `PASS` |
| **AD-R26** | `/monthly` | Tổng kết tháng | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `monthly.read` | `ADMIN`, `MANAGER` | `GET /reports/monthly` | `PASS` |
| **AD-R27** | `/payment-methods` | Hình thức thanh toán | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `payment-methods.read` \| `payment-methods.write` | `ADMIN`, `MANAGER`, `CASHIER` *(chỉ xem)* | `/payment-methods` | `PASS` |
| **AD-R28** | `/void-reasons` | Lý do xóa/trả | Tường minh (`#L94`) *(kèm nhánh dư trong `CrudPage#L1836`)* | [void_reasons_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/void_reasons_page.dart) | `void-reasons.read` \| `void-reasons.write` | `ADMIN`, `MANAGER` | `/void-reasons` | `PASS` |
| **AD-R29** | `/devices` | Thiết bị | Vòng lặp `menu` | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `devices.read` \| `devices.write` | `ADMIN`, `MANAGER` | `/devices` | `PASS` |
| **AD-R30** | `/store-settings` | Cấu hình cửa hàng | Tường minh (`#L74`) | [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart) | `settings.read` \| `settings.write` | `ADMIN`, `MANAGER` *(chỉ xem)* | `GET/PUT /settings` | **Lỗi API `HTTP 500`** *(do `GET /settings` văng `Blob`)* |
| **AD-R31** | `/backup` | Sao lưu / khôi phục | Tường minh (`#L82`) | [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart) | Khóa cứng chỉ `ADMIN` (`auth_store.dart#L63-L65`) | Chỉ `ADMIN` | `/backups`, `/backups/restore` | `PASS` |

---

## 4. Các Trang Có Giao Diện Đầy Đủ Nhưng KHÔNG Thể Truy Cập Qua Route (Unreachable UI Pages)

| Mã Mục | Tên Màn Hình / Nhánh Giao Diện | File Nguồn & Quy Mô | Route Cũ Dự Kiến | Lý Do Không Thể Truy Cập & Hệ Quả |
|---|---|---|---|---|
| **UNR-01** | `LandingPage` (Cổng chào cũ tích hợp chung POS + Khách) | [landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart) (`2.420` dòng) | `/` | Đã bị gỡ khỏi [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart) khi tách Customer Website sang `:8084`. Hiện bên trong file vẫn còn 4 lời gọi `context.go('/customer')` (`#L1392`, `#L1420`, `#L1622`, `#L1956`) và chỉ còn được import trong file test widget cũ. |
| **UNR-02** | `CustomerHomePage` (Thực đơn gọi món Flutter cũ) | [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart) (`2.585` dòng) | `/customer` | Không còn `GoRoute(path: '/customer')` trong `main.dart`; truy cập `/#/customer` bị `redirect` đẩy về `/login` hoặc `/dashboard`. Bên trong vẫn còn 2 nút `context.go('/')` (`#L937`, `#L1031`). |
| **UNR-03** | `LoginPage(registerMode: true)` (Form tự đăng ký nhân viên) | [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L284-L358) | `/register` | Dù `LoginPage` có đầy đủ ô *Họ tên*, *Nhập lại mật khẩu* và gọi `POST /register` (`server.dart#L2335`), route `/register` tại [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L59-L62) bị đặt `redirect: (_, _) => '/login'` nên nhánh giao diện này không bao giờ hiển thị. |

---

## 5. Các Nghiệp Vụ Có Backend Endpoint / Bảng DB Nhưng Thiếu Route Giao Diện Trên Frontend (Missing UI Routes)

| Phân hệ Backend / Database | Endpoint Đang Hoạt Động Trên Backend | Bảng MySQL Liên Quan | Hiện Trạng Route Trên Frontend (`:8083` & `:8084`) | Phân Loại |
|---|---|---|---|---|
| **Quản lý Ca làm việc Thu ngân (Work Sessions)** | `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2228-L2333)) | `work_sessions` | **Không có route `/sessions`** và không có nút Mở ca / Kết ca trên `AppShell` hay `SaleLayoutPage`. | **Missing Route (Có API nhưng thiếu UI)** |
| **Topping món ăn (`toppings`)** | *Chưa tạo `crud('toppings', ...)`* | `toppings`, `product_toppings`, `order_item_toppings` | **Không có route `/toppings`** trong [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart) (chỉ có `/spices` và `/item-notes`). | **Out of Scope / Dự phòng mở rộng POS** |
| **Nhật ký hệ thống & Biến động kho** | Ghi ngầm trong các transaction Backend | `activity_logs`, `inventory_transactions` | **Không có route `/activity-logs` hay `/inventory-logs`** trên Admin Dashboard. | **Missing Viewer Route (Chỉ lưu DB)** |

---

## 6. Bảng Đối Chiếu Định Tuyến Tầng Nginx Reverse Proxy

| Đường dẫn HTTP Request | Trên Customer Website (`:8084` — [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf)) | Trên Admin Dashboard (`:8083` — [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf)) | Nhận Xét Kiểm Toán |
|---|---|---|---|
| `/api/public/ws` | Proxy WebSocket → `backend:8080/public/ws` | Rơi vào `location ^~ /api/` *(không có header `Upgrade` riêng cho `/api/public/ws`, chỉ có `/api/ws` và `/ws`)* | Đúng vai trò từng cổng (`:8084` dùng `/api/public/ws`; `:8083` dùng `/api/ws` & `/ws`). |
| `/api/*` | Proxy HTTP 1.1 → `backend:8080/*` | Proxy HTTP 1.1 → `backend:8080/*` | Đồng bộ; endpoint lạ `/api/does-not-exist` trả `401 application/json` (do middleware auth chạy trước 404). |
| `/public/uploads/*` | **Có proxy** `location ^~ /public/uploads/` → `backend:8080/public/uploads/` (trả `404 JSON` từ Backend nếu tên ảnh không tồn tại) | **Không có location proxy riêng** → rơi vào regex static file `.jpg/.png` của Nginx và trả `404 text/html` của Nginx nếu gọi trực tiếp không qua `/api/public/uploads/*` | `Api.resolveMediaUrl` trong Flutter đã tự ghép tiền tố `/api/public/uploads/...` nên ảnh trên UI vẫn hiển thị, nhưng hành vi URL tĩnh giữa 2 cổng không đồng nhất. |
| Đường dẫn bất kỳ `/xyz` | `try_files` trả `/index.html` (`HTTP 200`) → React Router xử lý | `try_files` trả `/index.html` (`HTTP 200`) → Flutter Web khởi chạy ở `/#/login` (bỏ qua pathname `/xyz` nếu không có `#`) | Chuẩn kiến trúc SPA, lưu ý SEO Soft-404 trên `:8084`. |


---

<!-- Nguồn thành phần 2/4: LINK_MAPPING.md -->

# LINK MAPPING — BẢN ĐỒ ÁNH XẠ TOÀN BỘ LIÊN KẾT & ĐIỀU HƯỚNG (AUDIT GIAI ĐOẠN 4)

Tài liệu này lập bản đồ chi tiết từng liên kết trong toàn bộ hệ thống theo đúng 7 thuộc tính bắt buộc: **Trang nguồn**, **Thành phần chứa liên kết**, **Đường dẫn / Hành động đích**, **Tồn tại Route**, **Quyền truy cập**, **Kết quả điều hướng thực tế**, và **Trạng thái lỗi / 404**.

---

## 1. Liên Kết Toàn Cục Trên APP-01: Customer Website (`http://localhost:8084`)

### 1.1. Header, Curtain Menu, Footer, Mobile Bottom Dock & Floating Orb

| Mã Link | Trang Nguồn | Thành Phần Chứa Liên Kết | Nhãn / Phần Tử | Đường Dẫn / Đích Điều Hướng | Route Tồn Tại? | Quyền Truy Cập | Kết Quả Điều Hướng Thực Tế | Lỗi / 404? |
|---|---|---|---|---|:---:|---|---|---|
| **CW-L01** | Mọi trang | `Header` ([Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L148-L156)) | Logo `L'Âme & Lửa` (`brand-crest`) | `/` | Có | Công khai | Chuyển mượt về đầu Trang chủ `/` | Không (`PASS`) |
| **CW-L02** | Mọi trang | `Header` Desktop Nav (`#L159-L173`) | 5 mục `I Trang Chủ` .. `V Liên Hệ` (`NavLink`) | `/`, `/menu`, `/reservation`, `/about`, `/contact` | Có | Công khai | Điều hướng SPA + gạch chân vàng đúng trang đang mở | Không (`PASS`) |
| **CW-L03** | Mọi trang *(khi có mã)* | `Header` Ticket Pill (`#L177-L186`) | Viên thuốc xanh `RSV-XXXXXX` hoặc `KH-XXXX` | Nếu có `activeReservationCode` → `/reservation`; ngược lại → `/menu` | Có | Công khai | ⚠️ **Lệch đích hiển thị:** (1) Với `RSV-XXXXXX`, mở `/reservation` ở tab *Đặt bàn mới* thay vì tab *Tra cứu mã đặt bàn*; (2) Với `KH-XXXX`, chuyển sang `/menu` nhưng **không mở `CartDrawer`** nơi chứa khung theo dõi đơn! | **Lỗi điều hướng ngữ cảnh (`[NAV-BUG-02]`)** |
| **CW-L04** | Mọi trang | `Header` Actions (`#L188-L200`) | Nút `Khay món` + badge số lượng | Gọi `openCart()` | State Drawer | Công khai | Mở ngăn kéo phải `CartDrawer` | Không (`PASS`) |
| **CW-L05** | Mọi trang (`> 1120px`) | `Header` Desktop CTA (`#L202-L210`) | `MagneticButton` `"Đặt Bàn"` | `/reservation` | Có | Công khai | Chuyển tới trang Đặt bàn | Không (`PASS`) |
| **CW-L06** | Mọi trang (`<= 1120px`) | `Header` Curtain Trigger (`#L212-L226`) | Nút `"MENU"` / `"ĐÓNG"` | Bật/tắt `menuOpen` | State Overlay | Công khai | Mở/đóng màn nhung toàn màn hình `CurtainMenu` | Không (`PASS`) |
| **CW-L07** | Mọi trang | `CurtainMenu` (`#L244-L271`) | 5 mục lớn `I..V` + đóng menu | `/`, `/menu`, `/reservation`, `/about`, `/contact` | Có | Công khai | Đóng rèm menu & chuyển trang mượt | Không (`PASS`) |
| **CW-L08** | Mọi trang | `CurtainMenu` Concierge (`#L302-L320`) | Nút SĐT `028 3824 8899` & nút `"Đặt Bàn Ngay"` | `tel:02838248899` & `/reservation` | Giao thức OS / Có | Công khai | Mở trình gọi điện của thiết bị / chuyển tới `/reservation` | Không (`PASS`) |
| **CW-L09** | Mọi trang | `Footer` Top Band ([Footer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Footer.tsx#L28-L35)) | `"Đặt Bàn Ngay"` & `"Xem Thực Đơn"` | `/reservation` & `/menu` | Có | Công khai | Điều hướng tới `/reservation` hoặc `/menu`, tự cuộn lên đầu trang | Không (`PASS`) |
| **CW-L10** | Mọi trang | `Footer` Cột 1 & Cột 2 (`#L44`, `#L79-L94`) | Logo thương hiệu + 5 liên kết *Khám phá* | `/`, `/menu`, `/reservation`, `/about`, `/contact` | Có | Công khai | Điều hướng chính xác cả 5 trang | Không (`PASS`) |
| **CW-L11** | Mọi trang | `Footer` Cột 4 (`#L133`, `#L139`) | Số điện thoại & Email liên hệ | `tel:02838248899` & `mailto:concierge@lameetlua.vn` | Giao thức OS | Công khai | Gọi ứng dụng Điện thoại / Mail trên máy khách | Không (`PASS`) |
| **CW-L12** | Mọi trang | `Footer` Bottom (`#L155-L161`) & `SmoothScrollAndOrb` ([SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx#L126-L131)) | `"LÊN ĐẦU TRANG ↑"` & Nút tròn tiến độ `%` | `window.scrollTo({ top: 0, behavior: 'smooth' })` | Neo trang | Công khai | Cuộn mượt về đầu trang hiện tại | Không (`PASS`) |
| **CW-L13** | Mọi trang (`<= 820px`) | `MobileBottomDock` ([MobileBottomDock.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/MobileBottomDock.tsx#L15-L60)) | `Trang chủ`, `Thực đơn`, `Đặt bàn`, `Khay món`, `Gọi quán` | `/`, `/menu`, `/reservation`, `openCart()`, `tel:02838248899` | Có / State / OS | Công khai | Chuyển trang / mở giỏ / gọi hotline; tự ẩn khi Drawer đang mở | Không (`PASS`) |

---

### 1.2. Liên Kết Nội Trang, Thẻ Nhấn Được (Clickable Cards) & Drawers Trên APP-01

| Mã Link | Trang Nguồn | Thành Phần Chứa Liên Kết | Nhãn / Phần Tử Tương Tác | Đường Dẫn / Hành Động Đích | Route Tồn Tại? | Kết Quả Điều Hướng Thực Tế | Lỗi / 404? |
|---|---|---|---|---|:---:|---|---|
| **CW-L14** | `/` (`HomePage`) | `HeroSection` ([HeroSection.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/home/HeroSection.tsx#L97-L105)) | 2 nút `"Đặt Bàn Trực Tuyến"` & `"Khám Phá Thực Đơn"` | `/reservation` & `/menu` | Có | Điều hướng SPA chuẩn xác | Không (`PASS`) |
| **CW-L15** | `/` (`HomePage`) | `HeroSection` Spotlight Card (`#L127-L158`) | Thẻ nổi *Tuyệt tác Bếp trưởng* (`button`) | `openDishDetail(spotlightDish.product_id)` | State Modal | Mở ngăn kéo `DishDetailModal` tải `GET /api/public/products/<id>` | Không (`PASS`) |
| **CW-L16** | `/` (`HomePage`) | Chương I Giới thiệu ([HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L158-L165)) | `"Khám Phá Câu Chuyện"` & `"Xem Toàn Bộ Thực Đơn"` | `/about` & `/menu` | Có | Điều hướng SPA chuẩn xác | Không (`PASS`) |
| **CW-L17** | `/` (`HomePage`) | Chương II Lookbook (`#L180-L294`) | Nút `"Mở Thực Đơn Đầy Đủ"`, khung ảnh lớn, 6 dòng `01..06`, nút `"Chi tiết khẩu vị"`, nút `"+ CHỌN MÓN"` | `/menu`, `openDishDetail(id)`, `handleQuickAdd(dish)` | Có / State | Nút con dùng `e.stopPropagation()` nên bấm `+ CHỌN MÓN` thêm thẳng vào giỏ mà không mở nhầm modal | Không (`PASS`) |
| **CW-L18** | `/` (`HomePage`) | Chương III Câu chuyện (`#L311-L314`) | `"Trải Nghiệm Tối Nay"` | `/reservation` | Có | Chuyển tới `/reservation` | Không (`PASS`) |
| **CW-L19** | `/` (`HomePage`) | Chương IV Không gian — Khung ảnh thẻ (`#L371-L379`) | `ParallaxImage` mang thuộc tính `cursorLabel="Đặt khu này"` | **Không gắn `<Link>` hay `onClick`** | — | ⚠️ ** Giả tương tác:** Trên Desktop con trỏ biến thành nút mời bấm `"ĐẶT KHU NÀY"`, nhưng nhấn chuột vào ảnh không có bất kỳ phản hồi nào | **Thẻ mời bấm nhưng không có hành động (`[NAV-BUG-03]`)** |
| **CW-L20** | `/` (`HomePage`) | Chương IV Không gian — Link chân thẻ (`#L397-L402`) | `"ĐẶT BÀN KHU VỰC NÀY ↗"` | `/reservation?area=${area.area_id}` (`13`, `14`, `15`) | Có | Chuyển sang `/reservation` và chọn sẵn đúng thẻ Khu vực tương ứng | Không (`PASS`) |
| **CW-L21** | `/` (`HomePage`) | Chương V Đánh giá (`#L453-L464`) | Các tab `01..04` tên thực khách | `setActiveReviewIdx(idx)` | State tại chỗ | Đổi trích dẫn đánh giá mượt mà | Không (`PASS`) |
| **CW-L22** | `/` (`HomePage`) | Chương VI Sự kiện (`#L509-L514`) | Link CTA động từ DB (`ev.cta_link`):<br>1. `/reservation?occasion=Chef+Tasting+Menu`<br>2. `/reservation?time=17:30`<br>3. `/contact?subject=Dat+Tiec+VIP` | `/reservation` & `/contact` | Có | Điều hướng đúng trang; tuy nhiên Sự kiện #3 điền chuỗi không dấu `"Dat Tiec VIP"` vào ô Chủ đề trên `/contact` (ghi đè tiêu đề tiếng Việt có dấu mặc định) | **Nhỏ (`[NAV-BUG-06]`)** |
| **CW-L23** | `/` (`HomePage`) | Chương VI Vé Coupon (`#L535-L551`) | Các vé `NOCTURNE15`, `LAME200` | Sao chép mã + lưu `selectedCouponCode` + `openCart()` | State Drawer | Áp mã giảm giá và mở ngay `CartDrawer` | Không (`PASS`) |
| **CW-L24** | `/menu` | `MenuPage` ([MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx)) | Chip coupon, ô tìm kiếm, 4 nút lọc giá, nút Signature, dải tab danh mục, ảnh/tên món, nút `+ CHỌN MÓN` / `- +`, nút `"Mở Khay Tuyển Chọn"` | State bộ lọc, `openDishDetail(id)`, `addItem`, `openCart()` | State | Toàn bộ nút và thẻ món ăn hoạt động đúng chức năng, khóa nút khi hết hàng | Không (`PASS`) |
| **CW-L25** | Drawer toàn cục | `DishDetailModal` ([DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx#L258-L289)) | Thẻ *Gợi ý thưởng thức kết hợp* (`pairings`) & nút `"Thêm vào khay"` | `openDishDetail(p.product_id)` & `handleAdd` → đóng modal + `openCart()` | State Drawer | Chuyển đổi sang món gợi ý ngay trong ngăn kéo; sau khi thêm món tự mở `CartDrawer` | Không (`PASS`) |
| **CW-L26** | Drawer toàn cục | `CartDrawer` ([CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L75-L82), `#L208-L218`) | `"Khám Phá Thực Đơn"` (khi giỏ trống) & `"Tiếp Tục Đặt Bàn Kèm Thực Đơn Này"` | `navigate('/menu')` & `navigate('/reservation?with_preorder=1')` | Có | ⚠️ Nếu người dùng đang đứng sẵn ở `/reservation` tại tab *Tra cứu mã đặt bàn* hoặc màn hình *Thẻ đặt bàn vừa tạo* rồi mở giỏ bấm `"Tiếp Tục Đặt Bàn..."`, trang không tự chuyển về tab *Đặt bàn mới* (`tab='BOOK'`) vì `ReservationPage` không lắng nghe `with_preorder=1` | **Nhỏ (`[NAV-BUG-05]`)** |
| **CW-L27** | `/reservation` | `ReservationPage` ([ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L772-L785)) | Link `"Muốn chọn sẵn món ăn trước? Mở Thực đơn →"` (khi giỏ trống) | `/menu` | Có | Chuyển sang trang Thực đơn `/menu` | Không (`PASS`) |
| **CW-L28** | `/about` | `AboutPage` ([AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx#L77-L84)) | `"Đặt Bàn Trải Nghiệm"` & `"Khám Phá Thực Đơn"` | `/reservation` & `/menu` | Có | Chuyển sang `/reservation` và `/menu` | Không (`PASS`) |
| **CW-L29** | `/contact` | `ContactPage` ([ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L102-L109), `#L152-L159`) | Link `"MỞ CHỈ ĐƯỜNG GOOGLE MAPS"` & Khung bản đồ SVG Quận 1 + `tel:` + `mailto:` | `https://www.google.com/maps/search/?api=1&query=...` (`target="_blank"`), `tel:`, `mailto:` | URL ngoài (`HTTP 200`) | Mở tab mới Google Maps đúng địa chỉ `88 Đồng Khởi, Quận 1` | Không (`PASS`) |

---

## 2. Liên Kết Điều Hướng Trên APP-02: Admin & POS Dashboard (`http://localhost:8083`)

| Mã Link | Trang Nguồn | Thành Phần Chứa Liên Kết | Nhãn / Phần Tử | Đường Dẫn / Hành Động Đích | Route Tồn Tại? | Kiểm Tra Quyền Phía UI? | Kết Quả Điều Hướng Thực Tế | Lỗi / 404? |
|---|---|---|---|---|:---:|---|---|---|
| **AD-L01** | `/#/login` | `LoginPage` ([login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L227-L244)) | Nút góc trên trái `"← Trang chủ"` | `context.go('/')` | Có (Redirect) | Không cần đăng nhập | 🔴 **Vòng lặp tự quay về chỗ cũ:** Do người dùng ở `/login` chưa đăng nhập, `context.go('/')` bị `GoRouter.redirect` (`main.dart#L33-L35`) đẩy ngược về `/login`! Không dẫn ra Customer Website `:8084` và không có tác dụng gì. | **Redirect sai / Dead Loop (`[NAV-BUG-01]`)** |
| **AD-L02** | `/#/login` | `LoginPage` (`#L54-L78`) | Nút `"Đăng nhập"` (`submit()`) | `POST /api/login` → `context.go(landingRouteForStaff())` | Có | Theo quyền nhân sự | `ADMIN` / `MANAGER` / `CASHIER` (có `dashboard.read`) → `/#/dashboard`; vai trò không có `dashboard.read` → `/#/layout` | Không (`PASS`) |
| **AD-L03** | Mọi trang nội bộ | `AppShell` Sidebar Logo ([app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L104-L110)) | Khối thương hiệu `Restaurant POS` | `canViewDashboard ? '/dashboard' : '/layout'` | Có | Có (`canViewDashboard`) | Đưa về trang chủ quản trị phù hợp vai trò | Không (`PASS`) |
| **AD-L04** | Mọi trang nội bộ | `AppShell` Sidebar & Mobile Drawer (`#L261-L303`) | Mục `Tổng quan kinh doanh` + 26 mục trong 4 nhóm `menu` | `/dashboard` + 26 đường dẫn trong `menu.dart` | Có (100% khớp `GoRoute`) | Có lọc bằng `AuthStore.canAccessPathSync` | Chỉ hiển thị đúng các phân hệ nhân viên được cấp quyền xem/ghi; nhấn vào chuyển route tức thì | Không (`PASS`) |
| **AD-L05** | Mọi trang nội bộ | `AppShell` Đáy Sidebar (`#L315-L322`), Topbar Desktop (`#L532-L551`), AppBar Mobile (`#L685-L692`) | Nút tắt `"Quản lý Đặt bàn"` / `"Lịch đặt bàn"` | `context.go('/reservations')` | Có | ⚠️ **Không lọc quyền** | Nếu `ADMIN` tắt quyền `reservations.read` & `reservations.write` của một vai trò trong `/#/roles`, cả 3 nút này vẫn hiện; bấm vào sẽ bị `GoRouter` âm thầm ép nhảy về `/layout` (nếu đang ở `/layout` thì bấm nút không có hiện tượng gì) | **Lệch hiển thị quyền (`[NAV-BUG-04]`)** |
| **AD-L06** | Mọi trang khác `/layout` | `AppShell` Topbar Desktop (`#L505-L530`) | Nút xanh `"Bán hàng POS"` / `"POS"` | `context.go('/layout')` | Có | Mọi NV đều có quyền `/layout` | Chuyển nhanh ra màn hình Bán hàng POS | Không (`PASS`) |
| **AD-L07** | Mọi trang nội bộ | `AppShell` Đáy Sidebar (`#L326-L353`), Topbar (`#L552-L563`), AppBar Mobile (`#L693-L700`) | Nút đỏ `"Đăng xuất"` | Hộp thoại xác nhận → `AuthStore.clear()` → `context.go('/login')` | Có | Đã đăng nhập | Xóa token trên trình duyệt và chuyển về `/#/login` *(lưu ý: chưa gọi API hủy token trên server & chưa ngắt kết nối WebSocket ngầm)* | Không 404 *(Lưu ý bảo mật phiên)* |
| **AD-L08** | Mọi trang nội bộ (`< 900px`) | `AppShell` Mobile `NavigationBar` (`#L597-L640`, `#L724-L740`) | 5 tab: `Tổng quan`, `Bán POS`, `Mặt hàng`, `Bàn ăn`, `Menu` | `/dashboard`, `/layout`, `/products`, `/tables`, `openDrawer()` | Có | ⚠️ Chỉ kiểm tra `canViewDashboard`, **chưa kiểm tra quyền `/products` & `/tables`** | Hoạt động tốt với quyền mặc định; nếu thu hồi quyền `products.read` hoặc `tables.read`, tab vẫn hiện nhưng chạm vào sẽ bị đẩy về `/layout` | **Lệch hiển thị quyền (`[NAV-BUG-04]`)** |
| **AD-L09** | `/#/reservations` | `ReservationsPage` ([reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L311-L315), `#L820-L829`) | Nút `SnackBarAction("Mở POS")` & nút `"Mở đơn POS KH-..."` (khi trạng thái `SEATED`) | `context.go('/layout')` | Có | Mọi NV đều vào được `/layout` | Chuyển sang `/layout`, tuy nhiên **chưa truyền `table_id` qua query param** nên `SaleLayoutPage` mặc định chọn bàn đầu tiên thay vì chọn đúng bàn vừa nhận khách | **Thiếu truyền ngữ cảnh bàn (`[NAV-BUG-07]`)** |
| **AD-L10** | `/#/layout` | `SaleLayoutPage` ([sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L1600`, `#L1698`, `#L3249-L3259`)) | `SegmentedButton` `"Bán hàng POS / Bố trí nút bán"`, 3 tab Mobile (`Bàn / Chọn món / Đơn`), thẻ bàn, thẻ món, `SnackBarAction("Mở bàn ngay")` | State nội trang + BottomSheet hóa đơn + Dialog thu tiền | State nội trang | ⚠️ Nút `"Bố trí nút bán"` không ẩn với `CASHIER` (thiếu `layout.write`) | Điều hướng nội bộ POS mượt; riêng `CASHIER` vào chế độ *Bố trí nút bán* bấm Thêm/Xóa/Đổi màu sẽ bị lỗi `403` từ Backend | **Chưa ẩn chế độ sửa POS cho Cashier** |
| **AD-L11** | `/#/orders` | `CrudPage` ([crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L1619`, `#L1934-L1945`)) | Nút icon con mắt `"Xem chi tiết đơn hàng"` (Desktop) / chạm thẻ `AppListCard` (Mobile) | Mở `AlertDialog` gọi `GET /api/public/orders/<code_or_id>` | Dialog | `orders.read` | Hiển thị chi tiết các món trong đơn hàng và tổng tiền | Không (`PASS`) |
| **AD-L12** | 19 trang `CrudPage` & `/#/void-reasons` | Thanh phân trang cuối bảng (`crud_page.dart#L2001-L2033`, `void_reasons_page.dart#L610-L639`) | Nút `<` (*Trang trước*) và `>` (*Trang sau*) | Đổi `_currentPage` (`15` dòng/trang) | State phân trang | Theo trang | Chuyển trang dữ liệu chính xác, tự khóa nút ở trang đầu và trang cuối | Không (`PASS`) |

---

## 3. Ánh Xạ Toàn Bộ Liên Kết Bên Ngoài (External & Protocol Links)

Đã kiểm tra trực tiếp bằng truy vấn HTTP `HEAD`/`GET` thực tế từ môi trường kiểm toán:

| Nhóm Liên Kết Ngoài | Nơi Xuất Hiện Trong Mã Nguồn / DB | URL / Mẫu Đường Dẫn | Trạng Thái HTTP Thực Tế | Phân Loại Nguồn Gốc |
|---|---|---|:---:|---|
| **Google Maps Chỉ Đường** | [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L76-L78) (`#L102`, `#L152`) | `https://www.google.com/maps/search/?api=1&query=88%20%C4%90%E1%BB%93ng%20Kh%E1%BB%9Fi...` | `HTTP 200` | **Hoạt động tốt (`PASS`)** |
| **Google Fonts Stylesheet** | [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L24-L27) | `https://fonts.googleapis.com/css2?family=Cormorant+Garamond...&display=swap` | `HTTP 200` | **Hoạt động tốt (`PASS`)** |
| **Google Fonts Preconnect Hints** | [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L22-L23) | `<link rel="preconnect" href="https://fonts.googleapis.com">` & `https://fonts.gstatic.com` | `HTTP 404` *(khi gọi GET `/` trực tiếp)* | **Bình thường từ phía máy chủ Google (KHÔNG phải lỗi dự án):** Thẻ `preconnect` chỉ mở sẵn kết nối DNS/TLS tới domain gốc; máy chủ CDN của Google mặc định trả `404` ở đường dẫn gốc `/`. |
| **Ảnh Ẩm Thực & Không Gian Unsplash (45 URL)** | `Header.tsx`, `HeroSection.tsx`, `HomePage.tsx`, `AboutPage.tsx`, `api.ts`, `login_page.dart`, `crud_page.dart`, `landing_page.dart` và dữ liệu MySQL (`products`, `table_areas`, `culinary_events`) | `https://images.unsplash.com/photo-...` (`45` URL độc lập) | **`45/45` đạt `HTTP 200`** | **Hoạt động tốt 100% (`PASS`)** |
| **Ảnh Món Ăn Thử Nghiệm Cũ (1 URL)** | Bảng `products` trong MySQL (món cũ `bơ`) | `https://encrypted-tbn0.gstatic.com/images?q=tbn:...` | `HTTP 200` | **Hoạt động (`PASS`)** *(nhưng là ảnh thumbnail độ phân giải thấp từ dữ liệu test cũ)* |
| **Giao thức Điện thoại & Email** | `Header.tsx`, `Footer.tsx`, `MobileBottomDock.tsx`, `ContactPage.tsx` | `tel:02838248899`, `mailto:concierge@lameetlua.vn` | Giao thức hệ điều hành | **Hợp lệ chuẩn RFC (`PASS`)** |


---

<!-- Nguồn thành phần 3/4: NAVIGATION_AUDIT.md -->

# NAVIGATION AUDIT — BÁO CÁO KIỂM TOÁN KIẾN TRÚC ĐIỀU HƯỚNG & LUỒNG REDIRECT (AUDIT GIAI ĐOẠN 4)

Báo cáo này đánh giá toàn diện 12 thành phần điều hướng trong toàn hệ thống (Customer Website `:8084` và Admin & POS Dashboard `:8083`), kèm phân tích chi tiết luồng chuyển hướng (Redirect) khi đăng nhập, đăng xuất, hết hạn phiên và vi phạm phân quyền.

---

## 1. Sơ Đồ Luồng Chuyển Hướng & Bảo Vệ Route (`GoRouter` & `React Router`)

```mermaid
flowchart TD
    subgraph CW["APP-01: Customer Website (:8084)"]
        CW_REQ["Truy cập URL bất kỳ"] --> CW_MATCH{"Khớp /, /menu,\n/reservation, /about, /contact?"}
        CW_MATCH -- "Có" --> CW_RENDER["Hiển thị trang + cuộn về (0,0)"]
        CW_MATCH -- "Không (path='*')" --> CW_HOME["Navigate to='/' replace\n(Soft-404 về Trang chủ)"]
    end

    subgraph AD["APP-02: Admin & POS Dashboard (:8083)"]
        AD_REQ["Truy cập /#/<path>"] --> AD_ROOT{"path == '/' hoặc\npath == '/customer'?"}
        AD_ROOT -- "Chưa đăng nhập" --> AD_LOGIN["Redirect -> /login"]
        AD_ROOT -- "Đã đăng nhập" --> AD_LAND["landingRouteForStaff()\n(/dashboard hoặc /layout)"]
        AD_REQ --> AD_AUTH{"Đã có Token\ntrong AuthStore?"}
        AD_AUTH -- "Chưa & không thuộc _publicPaths" --> AD_LOGIN
        AD_AUTH -- "Chưa & path == '/register'" --> AD_REG_TRAP["GoRoute('/register') ép\nRedirect -> /login"]
        AD_AUTH -- "Rồi & path == '/login' | '/register'" --> AD_LAND
        AD_AUTH -- "Rồi & path nội bộ" --> AD_PERM{"canAccessPath(path)?"}
        AD_PERM -- "False (VD: MANAGER/CASHIER\ngõ sai URL hoặc thiếu quyền)" --> AD_POS["Redirect âm thầm -> /layout"]
        AD_PERM -- "True (VD: ADMIN)" --> AD_EXIST{"Có GoRoute khớp?"}
        AD_EXIST -- "Có" --> AD_SHELL["Hiển thị trong AppShell"]
        AD_EXIST -- "Không (VD: ADMIN gõ /#/sai-url)" --> AD_ERR["Màn hình lỗi tiếng Anh mặc định\ncủa GoRouter (ngoài AppShell)"]
    end
```

---

## 2. Đánh Giá Chi Tiết Theo 12 Thành Phần Điều Hướng Yêu Cầu

### 2.1. Header (Thanh đầu trang)
- **Customer Website ([Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx)):**
  - Tự động ẩn khi cuộn xuống (`y > 280 && delta > 8`) và hiện lại ngay khi cuộn nhẹ lên, kèm vạch đo tiến độ cuộn vàng đồng `2.5px` trên đỉnh.
  - Trên màn hình `<= 1120px`, cụm 5 link chữ và nút *Đặt Bàn* tự thu gọn nhường chỗ cho nút `MENU` mở `CurtainMenu`.
  - **Vấn đề phát hiện:** Huy hiệu xanh lá `header-ticket-pill` (`#L177-L186`) hiển thị mã đặt bàn/mã đơn nhưng chưa truyền đúng trạng thái đích (không tự mở tab `LOOKUP` trên `/reservation` và không tự bật `CartDrawer` khi bấm vào mã đơn `KH-xxxx`).
- **Admin Dashboard ([app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L456-L569), `#L650-L702`):**
  - Hiển thị tên nhóm và tên trang hiện tại rõ ràng, kèm lối tắt nhanh *Bán hàng POS*, *Lịch đặt bàn* và *Đăng xuất*.
  - **Vấn đề phát hiện:** Nút *Lịch đặt bàn* trên cả Topbar Desktop và AppBar Mobile luôn hiển thị cứng mà không kiểm tra quyền `reservations.read`/`reservations.write`.

### 2.2. Footer (Chân trang)
- **Customer Website ([Footer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Footer.tsx)):**
  - Có đầy đủ băng rôn CTA đôi (*Đặt Bàn Ngay*, *Xem Thực Đơn*), 5 liên kết nội bộ, địa chỉ/giờ mở cửa đồng bộ từ API, liên kết `tel:` & `mailto:`, và nút cuộn về đầu trang. Trên Mobile `<= 600px` đã chừa khoảng đệm đáy `5.5rem` để không bị thanh `MobileBottomDock` che khuất.
- **Admin Dashboard:** Không sử dụng Website Footer toàn cục (đúng chuẩn ứng dụng Workspace/POS toàn khung hình).

### 2.3. Sidebar (Thanh bên)
- **Customer Website:** Không có Sidebar cố định; sử dụng hai ngăn kéo trượt bên phải (`DishDetailModal`, `CartDrawer`) có khóa cuộn nền (`overflow: hidden`) và đóng được bằng phím `Escape` hoặc chạm nền mờ.
- **Admin Dashboard ([app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L79-L361)):**
  - Rộng `272px` trên Desktop (`>= 900px`), phân 5 nhóm chức năng trực quan và lọc tự động từng dòng menu theo `AuthStore.canAccessPathSync`.
  - **Điểm trùng lặp điều hướng:** Ở chân Sidebar có thêm nút phụ `"Quản lý Đặt bàn"` (`#L315-L322`) và `"Đăng xuất"` (`#L326-L353`), khiến trên cùng một màn hình Desktop xuất hiện đồng thời **3 nút dẫn tới `/reservations`** và **2 nút Đăng xuất**.

### 2.4. Navigation Menu (Menu điều hướng di động & toàn màn hình)
- **Customer Website:**
  - `CurtainMenu` toàn màn hình hoạt động mượt, tự đóng khi đường dẫn thay đổi (`useEffect` theo `location.pathname`).
  - `MobileBottomDock` (`<= 820px`) gồm 5 nút thiết yếu nhất; 2 trang phụ `/about` và `/contact` không nằm trên thanh đáy mà truy cập qua nút `MENU` góc trên hoặc `Footer` (hợp lý về mật độ nút di động).
- **Admin Dashboard:**
  - Trên màn hình `< 900px`, kết hợp `Drawer` trượt trái (chứa toàn bộ danh mục) và `NavigationBar` cố định dưới đáy (`Tổng quan`, `Bán POS`, `Mặt hàng`, `Bàn ăn`, `Menu`), tự ẩn khi bàn phím ảo bật lên (`keyboardOpen`).
  - **Chi tiết lưu ý:** Khi nhân viên đang mở bất kỳ trang nào ngoài 4 trang đầu (ví dụ `/reservations`, `/orders`, `/employees`), hàm `_mobileNavIndex` (`app_shell.dart#L571-L583`) luôn tô sáng tab cuối cùng là **`Menu`**, nhưng khi bấm vào tab `Menu` thì hành động lại là mở `Drawer` chứ không phải một trang. Ngoài ra 2 tab `Mặt hàng` và `Bàn ăn` trên thanh đáy chưa ẩn động nếu vai trò bị thu hồi quyền.

### 2.5. Dropdown Menu & Bộ chọn lọc
- **Customer Website:** Thẻ `<select>` chọn bàn trống trong `CartDrawer` hoạt động tốt, chỉ liệt kê bàn `AVAILABLE`.
- **Admin Dashboard:**
  - `AppFilterPicker` tự thích ứng thông minh (dải `ChoiceChip` trên máy tính, `ModalBottomSheet` trên điện thoại).
  - `LookupDropdown` tải khóa ngoại bất đồng bộ và khóa vòng lặp cha–con 2 tầng trên `/categories`.
  - `PopupMenuButton` đổi màu nút bán nhanh trên `/layout` hoạt động tốt.
  - **Lỗi nghiêm trọng ở Dropdown Form (`[UI-BUG-02]`):** Hộp thoại sửa `/contacts` dùng nhầm bộ giá trị `status` của `/tables` (`AVAILABLE, OCCUPIED...`) dẫn tới kẹt xác thực form.

### 2.6. Button (Hệ thống nút bấm)
- Không phát hiện nút giả (`href="#"` hoặc `onClick={() => {}}` rỗng) trên Customer Website.
- Các nút gửi biểu mẫu đều có trạng thái `loading` + khóa `disabled` chống bấm đúp.
- **Vấn đề phát hiện trên Admin Dashboard:**
  1. Nút `"← Trang chủ"` trên `LoginPage` (`login_page.dart#L228`) bị vòng lặp tự chuyển hướng về lại `/login`.
  2. Nút `"+ Thêm mới"` vẫn xuất hiện trên `/contacts` dù các cột thông tin người gửi bị khóa `editable: false`.
  3. Nút `"Bố trí nút bán"` trên `/layout`, nút `"Lưu thay đổi"` trên `/store-settings` và các nút thao tác trên `/reservations` chưa tự khóa trên giao diện đối với nhân viên chỉ có quyền xem (`read`).

### 2.7. Card Có Thể Nhấn (Clickable Cards)
- **Customer Website:** Thẻ `HeroSection` Spotlight, dòng Lookbook `01..06`, thẻ món trên `/menu`, thẻ gợi ý `pairings` trong `DishDetailModal`, vé Coupon và bản đồ SVG Quận 1 đều phản hồi chính xác và hỗ trợ bàn phím (`role="button"`, `tabIndex={0}`, `Enter`).
- **Lỗi thẻ giả tương tác (`[NAV-BUG-03]`):** Khung ảnh không gian `ParallaxImage` trên `HomePage` (`#L371-L379`) truyền `cursorLabel="Đặt khu này"` làm con trỏ chuột hiện nhãn mời bấm `"ĐẶT KHU NÀY"`, nhưng bản thân thẻ ảnh không gắn sự kiện nhấn hay thẻ `<Link>`.
- **Admin Dashboard:**
  - Trên `/orders`, bản ghi Mobile (`AppListCard`) cho phép chạm toàn thẻ để mở chi tiết đơn (`crud_page.dart#L1619`), trong khi trên Desktop (`DataTable`) dòng dữ liệu không có `onSelectChanged` mà chỉ bấm được vào icon con mắt nhỏ ở cột cuối.
  - Trên `/dashboard`, 4 thẻ `KpiCard` (*Đơn hoàn tất, Bàn đang dùng, Sản phẩm, Khách hàng*) và danh sách *Hoạt động gần đây* chỉ hiển thị tĩnh, chưa hỗ trợ nhấn để chuyển nhanh sang `/orders`, `/tables`, `/products`, `/customers`.

### 2.8. Breadcrumb (Thanh đường dẫn phân cấp)
- **Customer Website:** **Không có Breadcrumb** (cấu trúc URL phẳng 1 cấp `/menu`, `/reservation`, `/about`, `/contact` nên không bắt buộc).
- **Admin Dashboard:** Chỉ có **nhãn phân cấp dạng văn bản tĩnh** trên Topbar/AppBar (ví dụ: dòng nhỏ `Quản lý Danh mục` phía trên tiêu đề `Mặt hàng` tại `app_shell.dart#L479-L500`), **không phải Breadcrumb có thể nhấn chuột**.

### 2.9. Pagination (Phân trang)
- **Customer Website:** Không chia trang số trên `/menu` (hiển thị toàn bộ thực đơn gom theo nhóm để lọc tức thì); phần Đánh giá khách hàng trên Trang chủ dùng thanh chuyển tab đánh số `01..04`.
- **Admin Dashboard:**
  - **19 trang `CrudPage` & `/void-reasons`:** Phân trang phía Client (`15` bản ghi/trang), tự động đưa `_currentPage` về `0` khi gõ tìm kiếm hoặc đổi bộ lọc, khóa nút `<` / `>` ở biên đầu/cuối. *(Điểm chưa đồng nhất nhỏ: `CrudPage` đặt chữ `Trang X / Y` bên trái hai mũi tên `< >`, còn `VoidReasonsPage` đặt chữ `Trang X / Y` nằm giữa `<` và `>`).*
  - **Trình sửa nút bán nhanh POS (`/layout`):** Chia 6 trang cố định bằng `ChoiceChip` (`Trang 1` → `Trang 6`).
  - **Các danh sách chưa có phân trang:** `ReservationsPage` (`/#/reservations`), `EmployeesPage` (`/#/employees`), `BackupPage` (`/#/backup`) và tab `Đơn` thu gọn trên POS hiện kết xuất thẳng toàn bộ danh sách trả về mà chưa cắt trang.

### 2.10 & 2.11. Liên Kết Nội Bộ & Liên Kết Bên Ngoài
- **Liên kết chéo giữa 2 Frontend:** Hai ứng dụng `:8084` và `:8083` độc lập hoàn toàn, không chứa liên kết trỏ chéo sang nhau.
- **Liên kết ngoài:** Toàn bộ **48/48 URL tài nguyên & liên kết ngoài thực tế** (45 ảnh Unsplash, 1 ảnh Google static, 1 stylesheet Google Fonts, 1 link Google Maps Search) đều trả về **`HTTP 200 OK`**. Các thẻ mở tab mới (`target="_blank"`) trên `ContactPage.tsx` đã có `rel="noreferrer"`.

### 2.12. Kiểm Toán Redirect Sau Đăng Nhập, Đăng Xuất & Bắt Lỗi 404

| Kịch bản chuyển hướng | Nơi xử lý trong code | Hành vi thực tế | Đánh giá kiểm toán |
|---|---|---|---|
| **Sau khi Đăng nhập thành công** | [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L70-L72) & [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L105-L106) | Đưa về `/dashboard` nếu có `dashboard.read` (`ADMIN`, `MANAGER`, `CASHIER` mặc định), ngược lại đưa về `/layout`. *Lưu ý: không lưu URL đích ban đầu (`?from=...`) nếu người dùng bị đẩy ra `/login` khi gõ trực tiếp link sâu.* | Hoạt động ổn định *(thiếu `returnUrl`)* |
| **Đã đăng nhập nhưng mở lại `/#/login`** | [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L39-L41) | Tự động chuyển thẳng vào `/dashboard` hoặc `/layout`. | `PASS` |
| **Sau khi bấm Đăng xuất** | [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L19-L33) | Hỏi xác nhận → xóa `SharedPreferences` → `context.go('/login')`. **Chưa gọi API thu hồi token trên MySQL và chưa đóng kết nối `RealtimeSync` WebSocket.** | Điều hướng đúng, cần bổ sung hủy phiên phía Server |
| **Khi Token hết hạn / bị khóa (`HTTP 401`)** | [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart#L106-L114) & [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L20) | Tự động xóa `SharedPreferences` và gọi `router.go('/login')` ngay khi bất kỳ API nội bộ nào trả `401`. | `PASS` |
| **Truy cập URL không tồn tại (`/#/khong-ton-tai`) trên `:8083`** | [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L42-L48) & [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L62) | ⚠️ **Bất đối xứng theo vai trò (`[NAV-BUG-08]`):**<br>- Với `ADMIN`: `canAccessPath` luôn trả `true` → `GoRouter` không tìm thấy route và văng màn hình lỗi tiếng Anh thô (`Page Not Found — GoException`) mất khung `AppShell`.<br>- Với `MANAGER` / `CASHIER`: `canAccessPath` trả `false` → bị đẩy âm thầm về `/layout` như thể không đủ quyền thay vì báo 404! | **Thiếu `errorBuilder` / trang 404 nội bộ** |
| **Truy cập URL không tồn tại (`/khong-ton-tai`) trên `:8084`** | [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L75) & [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L50-L52) | Nginx trả `200 text/html` và React `<Route path="*">` tự `replace` về Trang chủ `/`. Người dùng không gặp màn hình trắng, nhưng thiếu thông báo trang không tồn tại và tạo Soft-404 với công cụ tìm kiếm. | **Soft-404 Redirect** |


---

<!-- Nguồn thành phần 4/4: BROKEN_LINK_REPORT.md -->

# BROKEN LINK & ROUTE DEFECT REPORT — BÁO CÁO LỖI LIÊN KẾT & ĐỊNH TUYẾN (AUDIT GIAI ĐOẠN 4)

Báo cáo này tổng hợp và phân loại toàn bộ các vấn đề về liên kết, định tuyến và chuyển hướng phát hiện được trong Giai đoạn 4 theo đúng 9 nhóm lỗi kiểm toán, đồng thời tách biệt rõ ràng hành vi của máy chủ bên ngoài với lỗi nội tại của dự án.

---

## 1. Bảng Tóm Tắt Theo 9 Nhóm Vấn Đề Kiểm Toán

| Nhóm vấn đề kiểm toán | Số lượng phát hiện | Trạng thái & Mã tham chiếu |
|---|:---:|---|
| **1. Dead Link (Liên kết chết / tự quay vòng vô tác dụng)** | `1` | 🔴 Có — `[NAV-BUG-01]` (Nút `"← Trang chủ"` trên `/#/login`) |
| **2. Broken Route (Route tồn tại nhưng văng lỗi khi mở / thiếu màn hình 404)** | `2` | 🔴 Có — `[UI-BUG-01]` (`/#/store-settings` văng `HTTP 500`), `[NAV-BUG-08]` (`GoException` tiếng Anh khi `ADMIN` mở URL lạ) |
| **3. Duplicate Route / Duplicate Nav Controls (Trùng lặp định tuyến / nút điều hướng)** | `3` | 🟡 Có — `[NAV-BUG-09]` (`GoRoute('/')` trùng `redirect` gốc; nhánh `/void-reasons` thừa trong `CrudPage`; lặp 3 nút `/reservations` trên cùng màn hình) |
| **4. Missing Route (Có API/DB hoặc luồng nghiệp vụ nhưng thiếu Route UI)** | `2` | 🟡 Có — `[NAV-BUG-10]` (Thiếu route UI cho `/sessions/*` quản lý ca thu ngân; thiếu cột sửa `cta_link` sự kiện trên `/#/events`) |
| **5. Redirect sai / Bất đối xứng** | `3` | 🟠 Có — `[NAV-BUG-01]`, `[NAV-BUG-08]`, và Soft-404 `path="*"` trên Customer Website |
| **6. Route không có giao diện (Pure Redirect Routes)** | `3` | 🔵 Có — `/`, `/register` và nhánh ảo `/customer` trong `myapp/frontend/lib/main.dart` |
| **7. Trang có giao diện nhưng không thể truy cập (Unreachable UI)** | `3` | 🟠 Có — `LandingPage` (`2.420` dòng), `CustomerHomePage` (`2.585` dòng) và `LoginPage(registerMode: true)` |
| **8. Nút / Thẻ không có hành động (No-op Interactive Element)** | `2` | 🟠 Có — `[NAV-BUG-03]` (Ảnh không gian hiện con trỏ `"ĐẶT KHU NÀY"` nhưng bấm không chạy), `[NAV-BUG-04]` (Nút `/reservations` bấm đứng im khi đang ở `/layout` mà không có quyền) |
| **9. Link dẫn đến sai trang / thiếu trạng thái đích** | `4` | 🟠 Có — `[NAV-BUG-02]` (`header-ticket-pill`), `[NAV-BUG-05]` (`?with_preorder=1`), `[NAV-BUG-06]` (`?subject=Dat+Tiec+VIP`), `[NAV-BUG-07]` (`Mở đơn POS` không truyền `table_id`) |

---

## 2. Chi Tiết Từng Lỗi Phát Hiện Từ Dự Án (Có Bằng Chứng Mã Nguồn)

### 🔴 [NAV-BUG-01] Nút `"← Trang chủ"` trên trang Đăng nhập Admin (`/#/login`) bị vòng lặp tự chuyển hướng về chính `/#/login`
- **Phân loại:** Dead Link / Redirect sai
- **Mức độ:** **High (UX lỗi trực diện ngay màn hình đầu tiên của Admin Dashboard)**
- **Trang nguồn & Vị trí mã nguồn:**
  - Nút bấm tại [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L227-L244): `onPressed: loading ? null : () => context.go('/')`.
  - Bộ chặn điều hướng tại [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L33-L35):
    ```dart
    if (path == '/' || path == '/customer') {
      return loggedIn ? await AuthStore.landingRouteForStaff() : '/login';
    }
    ```
- **Bước tái hiện & Kết quả thực tế:** Mở `http://localhost:8083/#/login` khi chưa đăng nhập → bấm nút `"← Trang chủ"` ở góc trên trái form → `GoRouter` điều hướng tới `/`, thấy `loggedIn == false` nên lập tức trả ngược về `/login`. Màn hình không đi đâu cả (di tích còn sót lại từ trước khi tách Customer Website sang cổng `:8084`).

---

### 🟠 [NAV-BUG-02] Huy hiệu mã đặt bàn / mã đơn trên Header Customer Website (`header-ticket-pill`) dẫn tới trang nhưng không mở đúng khung tra cứu
- **Phân loại:** Link dẫn đến sai trạng thái đích
- **Mức độ:** **Medium–High**
- **Trang nguồn & Vị trí mã nguồn:** [Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L177-L186) kết hợp [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L60) và [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L174-L197).
- **Bằng chứng cụ thể:**
  1. **Khi khách có mã đơn gọi món tại bàn (`activeOrderCode = "KH-xxxx"`, không có `activeReservationCode`):** Link trỏ tới `to="/menu"` mà **không gọi `openCart()`**. Trên trang `/menu` không có khu vực nào hiển thị trạng thái đơn `KH-xxxx` (khung `Đơn đang phục vụ` nằm bên trong `CartDrawer`), khiến khách bấm vào mã đơn của mình mà không thấy đơn đâu.
  2. **Khi khách có mã đặt bàn (`activeReservationCode = "RSV-xxxxxx"`):** Link trỏ tới `to="/reservation"`, nhưng `ReservationPage` luôn khởi tạo `tab = 'BOOK'` (form đặt bàn mới rỗng sau khi chuyển trang) thay vì mở tab `'LOOKUP'` và tự tra cứu thẻ đặt bàn `RSV-xxxxxx`.

---

### 🟠 [NAV-BUG-03] Thẻ ảnh Không gian nhà hàng trên Trang chủ hiện con trỏ mời bấm `"ĐẶT KHU NÀY"` nhưng nhấn chuột không có hành động
- **Phân loại:** Thẻ hiển thị tương tác nhưng không có hành động (No-op Card Media)
- **Mức độ:** **Medium**
- **Trang nguồn & Vị trí mã nguồn:** [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L371-L379) và [Reveal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/Reveal.tsx#L175-L201).
- **Bằng chứng:** `ParallaxImage` được truyền prop `cursorLabel="Đặt khu này"`, kích hoạt `CustomCursor` phồng to thành nút chữ `"ĐẶT KHU NÀY"` khi rê chuột lên ảnh của 3 khu vực bàn ăn. Tuy nhiên cả `.space-card__img` lẫn `ParallaxImage` đều chỉ là thẻ `<div>` thuần túy không có `<Link>` hay `onClick` (chỉ có dòng chữ nhỏ bên dưới ở dòng `397–402` mới thực sự gắn `<Link to="/reservation?area=...">`).

---

### 🟠 [NAV-BUG-04] Các nút tắt cố định trên `AppShell` (`/reservations`, `/products`, `/tables`) không đồng bộ ẩn theo quyền RBAC động
- **Phân loại:** Hiển thị liên kết vượt quyền / Bấm không phản hồi khi bị chặn ngầm
- **Mức độ:** **Medium**
- **Trang nguồn & Vị trí mã nguồn:** [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L315-L322), `#L532-L551`, `#L609-L618`, `#L685-L692`.
- **Bằng chứng:** Danh sách menu cuộn ở giữa Sidebar đã lọc đúng theo `AuthStore.canAccessPathSync`, nhưng 3 nút tắt `"Quản lý Đặt bàn"` / `"Lịch đặt bàn"` (ở chân Sidebar, Topbar Desktop, AppBar Mobile) và 2 tab `"Mặt hàng"` / `"Bàn ăn"` (trên `NavigationBar` Mobile) được vẽ cố định. Nếu `ADMIN` tắt các quyền này của một vai trò trong `/#/roles`, nhân viên vẫn nhìn thấy nút; khi đang đứng ở `/layout` mà bấm vào các nút đó, `GoRouter.redirect` trả lại `/layout` khiến nút bấm trông như bị liệt hoàn toàn mà không có thông báo giải thích.

---

### 🟡 [NAV-BUG-05] Tham số `?with_preorder=1` từ `CartDrawer` sang `/reservation` chưa được xử lý khi `ReservationPage` đang mở sẵn
- **Phân loại:** Link nội bộ thiếu đồng bộ trạng thái đích
- **Mức độ:** **Low–Medium**
- **Vị trí mã nguồn:** [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L75-L78) (`navigate('/reservation?with_preorder=1')`) và [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L49-L81).
- **Bằng chứng:** `ReservationPage` không đọc tham số `with_preorder` và chỉ đọc `area`, `time`, `occasion` một lần duy nhất trong hàm khởi tạo `useState` lúc mount lần đầu. Nếu khách đang ở `/reservation` (ví dụ đang mở tab `Tra cứu mã đặt bàn` hoặc vừa đặt xong một lịch `confirmedRes`), sau đó mở `CartDrawer` bấm `"Tiếp Tục Đặt Bàn Kèm Thực Đơn Này"`, ngăn kéo đóng lại nhưng màn hình vẫn kẹt ở tab `Tra cứu` thay vì chuyển sang form `Đặt bàn mới`.

---

### 🟡 [NAV-BUG-06] Liên kết CTA của Sự kiện #3 điền chủ đề không dấu `"Dat Tiec VIP"` & Admin không sửa được `cta_link` trên UI
- **Phân loại:** Query link làm giảm chất lượng nội dung đích & Thiếu trường cấu hình link trên Admin
- **Mức độ:** **Low–Medium**
- **Vị trí mã nguồn:** Dữ liệu bảng `culinary_events` (`event_id = 3`: `cta_link = '/contact?subject=Dat+Tiec+VIP'`), [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L18-L20), và [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L158-L171).
- **Bằng chứng:** Bấm `"Liên hệ Quản gia riêng"` ở cuối Trang chủ dẫn tới `/contact?subject=Dat+Tiec+VIP`, làm ô *Chủ đề liên hệ* hiện chữ không dấu `"Dat Tiec VIP"`. Đồng thời, cấu hình bảng `/events` trong `menu.dart` chưa khai báo 2 cột `cta_text` và `cta_link` (dù API `crud('events', ...)` ở `luxury_module.dart#L2248-L2249` đã hỗ trợ), nên Quản trị viên không thể chỉnh sửa đường dẫn đích của sự kiện từ giao diện Admin.

---

### 🟡 [NAV-BUG-07] Nút `"Mở đơn POS <mã>"` trên trang Quản lý Đặt bàn chuyển sang `/layout` nhưng không chọn sẵn bàn tương ứng
- **Phân loại:** Điều hướng thiếu truyền tham số ngữ cảnh
- **Mức độ:** **Low–Medium**
- **Vị trí mã nguồn:** [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L313), `#L821` và [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L392-L402).
- **Bằng chứng:** Sau khi xếp khách vào bàn VIP (ví dụ `table_id = 8`), bấm nút `"Mở đơn POS KH-..."` chỉ gọi `context.go('/layout')` không kèm `?table_id=8`. Khi `SaleLayoutPage` mở lên, `_ensureDefaultTableSelected()` tự chọn bàn đầu tiên trong danh sách (`tables.first`) thay vì bàn vừa nhận khách.

---

### 🟡 [NAV-BUG-08] Thiếu trang `404` (`errorBuilder`) trên Admin Dashboard gây hành vi lệch nhau giữa `ADMIN` và nhân viên khi mở URL sai
- **Phân loại:** Broken Unknown Route / Redirect bất đối xứng
- **Mức độ:** **Low–Medium**
- **Vị trí mã nguồn:** [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L26-L116) và [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L62).
- **Bằng chứng:** Khi gõ một đường dẫn không tồn tại như `http://localhost:8083/#/abc-xyz`:
  - Tài khoản `ADMIN` vượt qua `canAccessPath` (`true`) và gặp màn hình lỗi tiếng Anh mặc định của `GoRouter` (`Page Not Found — GoException: no routes for location: /abc-xyz`) thoát khỏi khung `AppShell`.
  - Tài khoản `MANAGER` hoặc `CASHIER` bị `canAccessPath` trả `false` nên bị `redirect` đẩy âm thầm về `/layout`, che giấu lỗi gõ sai URL.

---

### 🔵 [NAV-BUG-09] Dư thừa khai báo Route / Nhánh điều hướng cũ & 2 Trang lớn mồ côi (`5.005` dòng code không thể truy cập)
- **Phân loại:** Duplicate Redirect & Unreachable Pages
- **Mức độ:** **Low (Khả năng bảo trì)**
- **Danh sách bằng chứng:**
  1. [landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart) (`2.420` dòng) và [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart) (`2.585` dòng) còn nguyên trong `lib/pages/` kèm các lời gọi `context.go('/customer')` và `context.go('/')`, nhưng đã bị ngắt hoàn toàn khỏi `GoRouter`.
  2. Nhánh giao diện đăng ký `registerMode` trong [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L284-L358) không thể truy cập vì `GoRoute(path: '/register')` ở [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L59-L62) ép chuyển hướng về `/login`.
  3. `GoRoute(path: '/', redirect: (_, _) => '/login')` (`main.dart#L51-L54`) không bao giờ chạy tới vì hàm `redirect` tổng ở dòng `33–35` đã bắt mọi truy cập `/`.
  4. `if (_m.path == '/void-reasons') return const VoidReasonsPage();` tại [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L1836-L1838) là nhánh chết vì `main.dart#L94-L97` và `#L107` đã tách riêng `/void-reasons` ra khỏi `CrudPage`.

---

## 3. Phân Biệt Rõ Hành Vi Liên Kết Bên Ngoài Với Lỗi Nội Tại Của Dự Án

Theo đúng yêu cầu kiểm toán (*"Phải phân biệt link bên ngoài bị lỗi do website đích với lỗi do dự án"*), kết quả kiểm chứng thực tế trên **51 chuỗi URL ngoài** quét được toàn dự án như sau:

| Hiện tượng quan sát được khi quét tự động | URL Cụ Thể | Nguyên Nhân Thực Sự | Kết Luận: Lỗi Website Đích / Môi Trường Hay Lỗi Dự Án? |
|---|---|---|---|
| Trả `HTTP 404` khi gửi request `GET /` trực tiếp vào domain gốc | `https://fonts.googleapis.com` & `https://fonts.gstatic.com` trong `<link rel="preconnect">` ([index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L22-L23)) | Thẻ `rel="preconnect"` chỉ dùng để trình duyệt bắt tay DNS/TCP/TLS sớm tới máy chủ Google Fonts, hoàn toàn không tải trang HTML tại `/`. Bản thân file CSS font tại `https://fonts.googleapis.com/css2?...` trả **`HTTP 200`**. | **KHÔNG phải lỗi dự án và KHÔNG phải link hỏng** (Hành vi chuẩn của máy chủ Google CDN). |
| Bị chặn tải ảnh ngoài nếu mở trong trình duyệt Sandbox giới hạn domain | `https://images.unsplash.com/*`, `https://www.google.com/maps/*` | Khi kiểm tra trực tiếp bằng HTTP client (`curl` / Python `urllib`), **toàn bộ `45/45` link ảnh Unsplash, `1/1` link ảnh Google static và `1/1` link Google Maps đều trả `HTTP 200 OK`**. Việc chặn trong webview kiểm thử tự động là chính sách cô lập mạng của công cụ test, không phải link chết. | **KHÔNG phải lỗi dự án và KHÔNG phải lỗi website đích** (`100%` tài nguyên ngoài đang sống `HTTP 200`). |
| Chuỗi placeholder trong giao diện nhập liệu | `hintText: 'https://...'` tại [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L2815) | Chỉ là văn bản gợi ý (`placeholder`) trong ô nhập URL ảnh, không phải liên kết điều hướng. | **KHÔNG phải lỗi** (Văn bản gợi ý hợp lệ). |
| Đường dẫn ảnh upload nội bộ `/public/uploads/<name>` gọi trực tiếp không qua `/api` | `http://localhost:8083/public/uploads/*` trả `404 text/html` của Nginx, trong khi `http://localhost:8084/public/uploads/*` được proxy sang Backend | [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf) thiếu block `location ^~ /public/uploads/` (khác với [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L36-L40)). Hiện hàm `Api.resolveMediaUrl` trong Flutter đã tự lách qua `/api/public/uploads/*` nên UI không vỡ ảnh, nhưng nếu mở trực tiếp đường dẫn gốc từ DB trên domain `:8083` sẽ bị Nginx trả 404. | **Lỗi thiếu đồng bộ cấu hình Nginx của dự án (Mức Low)**. |


---
