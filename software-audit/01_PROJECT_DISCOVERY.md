# 01_PROJECT_DISCOVERY — KHẢO SÁT DỰ ÁN, CẤU TRÚC MÃ NGUỒN, CÔNG NGHỆ & MODULE (GIAI ĐOẠN 1)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 1 (Khám phá kiến trúc 2 Frontend + 1 Shared Backend + 1 MySQL 8.4, cây thư mục, phiên bản SDK/Container và danh mục 17 module kỹ thuật).

---

<!-- Nguồn thành phần 1/4: PROJECT_OVERVIEW.md -->

# PROJECT OVERVIEW — BÁO CÁO TỔNG QUAN DỰ ÁN (AUDIT GIAI ĐOẠN 1)

- **Thư mục gốc kiểm toán:** `/Users/aigen/Downloads/bai_thu-main`
- **Thời điểm khảo sát:** `2026-12-07`
- **Chế độ thực hiện:** **Read-Only Audit** *(0 chỉnh sửa mã nguồn, 0 thay đổi cấu trúc, 0 tác động ghi CSDL)*

> [!IMPORTANT]
> Kho mã nguồn hiện chứa **2 tầng dự án tồn tại song song**:
> 1. **Hệ thống vận hành chính (`myapp/`):** Kiến trúc **2 Frontend độc lập + 1 Shared Backend API + 1 MySQL 8.4** đang chạy thực tế trên 4 container Docker.
> 2. **Tầng khung dự án cũ không còn hoạt động ở thư mục gốc (`/`):** Khung Flutter rỗng (`pubspec.yaml` thiếu thư mục `lib/`), cấu hình MS SQL Server 2022 (`docker-compose.yml`), thư mục rỗng `login_app/` và tệp dump PostgreSQL ngoại lai (`myapp/frontend/backup.sql`).

---

## 1. Danh Sách Toàn Bộ Dự Án Con & Phân Tích Riêng Từng Ứng Dụng

| Mã định danh | Thư mục gốc của ứng dụng | Phân loại | Trạng thái vận hành | Cổng Host / Container | Quy mô mã nguồn |
|---|---|---|---|---|---|
| **APP-01** | `myapp/customer-web/` | **Frontend 1 (Customer Website)** | **Đang chạy (`Up`)** — Container `restaurant_customer` | `8084 -> 80` (Nginx) | `29` file trong `src/` (`8.991` dòng) |
| **APP-02** | `myapp/frontend/` | **Frontend 2 (Admin & POS Dashboard)** | **Đang chạy (`Up`)** — Container `restaurant_frontend` | `8083 -> 80` (Nginx) | `49` file trong `lib/` (`25.491` dòng) + `2` file test |
| **APP-03** | `myapp/backend/` | **Shared Backend REST + WS API** | **Đang chạy (`Up`)** — Container `restaurant_backend` | `127.0.0.1:8082 -> 8080` | `2` file trong `bin/` (`8.160` dòng) + `2` file test (`715` dòng) |
| **DB-01** | `myapp/docker-compose.yml` (`service: db`) | **Shared Database (MySQL 8.4)** | **Đang chạy (`Up / healthy`)** — Container `restaurant_mysql` | `127.0.0.1:3308 -> 3306` | Schema `restaurant_pos` gồm **40 bảng** |
| **LEGACY-01** | Thư mục gốc `/` (`pubspec.yaml`, `android/`..`windows/`) | Khung Flutter + Shelf + ODBC cũ | **Không hoạt động (Dormant / Broken)** — Không có thư mục `lib/` | Không có | Chỉ có khung runner mặc định của `flutter create` |
| **LEGACY-02** | Thư mục gốc `/docker-compose.yml` | Database MS SQL Server 2022 cũ | **Không chạy** — Không liên kết với `myapp/` | Khai báo `1433:1433` | `17` dòng YAML |
| **LEGACY-03** | `/login_app/` & `myapp/frontend/backup.sql` | Thư mục rỗng & Bản sao lưu PostgreSQL 16 cũ | **Dư thừa (Orphaned Artifacts)** | Không có | `login_app` trống (`0` file); `backup.sql` là dump `pg_dump 16.16` |

---

## 2. Mối Quan Hệ Giữa Các Dự Án Con (System Topology)

```mermaid
flowchart LR
    subgraph ActiveStack["Hệ Thống Vận Hành Thực Tế (myapp/docker-compose.yml - restaurant_network)"]
        CW["APP-01: Customer Website\n(React 19 + TS + Nginx :8084)"]
        AD["APP-02: Admin & POS Dashboard\n(Flutter 3.50 Web + Nginx :8083)"]
        BE["APP-03: Shared Backend API\n(Dart 3.14 + Shelf :8082 -> :8080)"]
        MY[("DB-01: MySQL 8.4\n(:3308 -> :3306)\n40 Bảng • Volume mysqldata")]
        VOL[("Shared Volume ./backups\n/backups/*.sql & /backups/uploads")]

        CW -->|"Nginx Proxy /api/* -> HTTP\n/api/public/ws -> WebSocket"| BE
        CW -->|"Nginx Proxy /public/uploads/*"| BE
        AD -->|"Nginx Proxy /api/* -> HTTP\n/api/ws?token=JWT -> WebSocket"| BE
        BE -->|"mysql1 TCP :3306"| MY
        BE <-->|"Đọc/Ghi ảnh & mysqldump"| VOL
    end

    subgraph DormantRoot["Tầng Dư Thừa Ở Thư Mục Gốc (Không kết nối vào myapp/)"]
        ROOT_PUB["/pubspec.yaml (untitled)\nThiếu thư mục lib/"]
        ROOT_SQL["/docker-compose.yml\nMS SQL Server 2022 (:1433)"]
        PG_DUMP["myapp/frontend/backup.sql\nPostgreSQL 16.16 Dump"]
        LOGIN_DIR["/login_app/ (Thư mục rỗng)"]
    end
```

### Đặc điểm liên kết kiến trúc đã kiểm chứng từ mã nguồn:
1. **Cô lập tầng dữ liệu:** Cả [api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts) (`APP-01`) lẫn [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart) (`APP-02`) **không chứa bất kỳ driver kết nối MySQL nào**. 100% tương tác dữ liệu đi qua HTTP REST và WebSocket của `APP-03`.
2. **Định tuyến Reverse Proxy độc lập:**
   - `APP-01` dùng [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf) ánh xạ `/api/*` → `http://backend:8080/*`, `/api/public/ws` → `http://backend:8080/public/ws` (kênh sự kiện công khai đã lọc dữ liệu nhạy cảm), và `/public/uploads/*` → `http://backend:8080/public/uploads/*`.
   - `APP-02` dùng [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf) ánh xạ `/api/*` → `http://backend:8080/*` và `/api/ws` → `http://backend:8080/ws` (kênh sự kiện nội bộ yêu cầu xác thực JWT nhân viên).
3. **Chia sẻ trạng thái nghiệp vụ qua CSDL duy nhất:** Khi khách đặt bàn (`POST /public/reservations`), đặt món tại bàn (`POST /public/orders`) hoặc gửi liên hệ (`POST /public/contacts`) từ `APP-01`, `APP-03` ghi vào `DB-01` và phát tín hiệu WebSocket `notifyPos(...)` sang `APP-02`. Ngược lại, khi nhân viên trên `APP-02` sửa thực đơn, cấu hình quán, duyệt bàn hoặc chuyển lịch đặt sang đơn POS (`POST /reservations/<id>/seat`), `APP-03` phát tín hiệu `notifyPublic(...)` để `APP-01` tự làm mới.

---

## 3. Điểm Khởi Chạy Của Từng Ứng Dụng (Application Entrypoints)

| Ứng dụng | Điểm khởi chạy mã nguồn | Lệnh chạy Dev / Local | Điểm khởi chạy Production (Docker) |
|---|---|---|---|
| **APP-01 (`customer-web`)** | [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L42) nạp [main.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/main.tsx#L10-L22) → khởi tạo `BrowserRouter`, `ToastProvider`, `StoreProvider`, `CartProvider` → render [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L44) | `cd myapp/customer-web && npm run dev` (`vite --port 8084 --host`, proxy `/api` về `127.0.0.1:8082` tại [vite.config.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/vite.config.ts#L6-L25)) | Multi-stage [Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/Dockerfile#L1-L15): `npm run build` → `nginx -g "daemon off;"` ở cổng `80` (publish `8084`) |
| **APP-02 (`frontend` Admin/POS)** | hàm `void main()` tại [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L19-L22) → cấu hình `GoRouter(initialLocation: '/login')` và chạy `MaterialApp.router` (`MyApp`). Bản Web nạp qua [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/web/index.html#L45). Bản Native nạp qua [AppDelegate.swift](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/ios/Runner/AppDelegate.swift#L6) (iOS) và [MainFlutterWindow.swift](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/macos/Runner/MainFlutterWindow.swift#L5) (macOS) | `cd myapp/frontend && flutter run --dart-define=API_BASE=http://127.0.0.1:8082` | Multi-stage [Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/Dockerfile#L1-L20): `flutter build web --release --pwa-strategy=none` → `nginx:alpine` ở cổng `80` (publish `8083`) |
| **APP-03 (`backend` API)** | hàm `Future<void> main()` tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2102-L2108) (nạp `part 'luxury_module.dart'` tại dòng `16`) → `connect()` → `initDatabase()` → `seed()` → `initLuxuryDatabase()` → `seedLuxuryGastronomy()` → `registerLuxuryRoutes()` → `io.serve(..., '0.0.0.0', 8080)` tại dòng `5900–5908` | `cd myapp/backend && dart run bin/server.dart` | [Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile#L15): `CMD ["dart", "run", "bin/server.dart"]` ở cổng `8080` (publish `127.0.0.1:8082`) |
| **LEGACY-01 (Root `/`)** | **Bị gãy / Không tồn tại:** [pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/pubspec.yaml) khai báo package Flutter `untitled` nhưng **không có thư mục `lib/` hay `lib/main.dart`** | Không thể khởi chạy | Không có Dockerfile |

---

## 4. Kiểm Kê Tài Liệu, README & Hướng Dẫn Hiện Có

| Đường dẫn tệp tài liệu | Dung lượng / Số dòng | Nội dung chính & Nhận định kiểm toán |
|---|---|---|
| [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md) | `22.456` bytes (`229` dòng) | Hướng dẫn sử dụng Restaurant POS phiên bản cũ (trước khi tách 2 Frontend). **Đã lỗi thời một phần:** vẫn mô tả khách hàng vào `http://localhost:8083` để mở `/customer` (trong khi hiện tại cổng `8083` đã chuyển thành Admin/POS độc lập và Customer Website chạy độc lập tại cổng `8084`), đồng thời hướng dẫn chạy Android Emulator dù `myapp/frontend/` không có thư mục `android/`. |
| [myapp/README.md](file:///Users/aigen/Downloads/bai_thu-main/myapp/README.md) | `22.456` bytes (`229` dòng) | **Bản sao trùng khớp 100%** (`diff` = 0 khác biệt) với `/README.md` ở thư mục gốc. |
| [myapp/frontend/README.md](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/README.md) | `17` dòng | README mặc định tự sinh của lệnh `flutter create` (*"A new Flutter project"*), chưa có tài liệu riêng cho Admin Dashboard. |
| [SOFTWARE_AUDIT_REPORT.md](file:///Users/aigen/Downloads/bai_thu-main/SOFTWARE_AUDIT_REPORT.md) | `84.794` bytes (`664` dòng) | Báo cáo kiểm định chất lượng lịch sử lập ngày `2026-12-05` đối với kiến trúc 1-Frontend cũ (`4.439` dòng `server.dart`, `29` bảng), ghi nhận 32 lỗi lịch sử và lộ trình sửa lỗi trước đây. |
| `myapp/customer-web/README.md` | *Chưa tồn tại* | Dự án con `myapp/customer-web/` chưa có file `README.md` riêng. |
| `myapp/backend/README.md` | *Chưa tồn tại* | Dự án con `myapp/backend/` chưa có file `README.md` riêng. |


---

<!-- Nguồn thành phần 2/4: PROJECT_STRUCTURE.md -->

# PROJECT STRUCTURE — CẤU TRÚC THƯ MỤC & TỆP CẤU HÌNH (AUDIT GIAI ĐOẠN 1)

---

## 1. Cây Thư Mục Toàn Dự Án (`/Users/aigen/Downloads/bai_thu-main`)

> [!NOTE]
> Danh sách dưới đây bao quát **100% thư mục và tệp mã nguồn/cấu hình** trong workspace (các thư mục sinh tự động như `.git/objects`, `node_modules/`, `.dart_tool/`, `build/`, `dist/`, `ephemeral/` đã được xác nhận tồn tại và tóm tắt gọn để dễ tra cứu).

```text
/Users/aigen/Downloads/bai_thu-main/
├── .git/                                      # Kho lịch sử Git
├── .gitattributes                             # Cấu hình thuộc tính dòng Git
├── .gitignore                                 # Quy tắc loại trừ Git cấp root (có loại trừ *.sql)
├── .idea/                                     # Cấu hình IDE JetBrains / Android Studio cấp root
├── .metadata                                  # Metadata Flutter CLI cấp root (legacy)
├── .dart_tool/                                # Bộ đệm Dart pub cấp root (legacy)
├── analysis_options.yaml                      # Cấu hình Dart Analyzer cấp root (loại trừ myapp/**)
├── docker-compose.yml                         # [LEGACY] Cấu hình MS SQL Server 2022 (:1433) không sử dụng
├── pubspec.yaml                               # [LEGACY] Khai báo package 'untitled' (thiếu thư mục lib/)
├── pubspec.lock                               # [LEGACY] Khóa phiên bản thư viện cấp root
├── README.md                                  # Tài liệu hướng dẫn sử dụng hệ thống (bản cũ 1-Frontend)
├── SOFTWARE_AUDIT_REPORT.md                   # Báo cáo kiểm định phần mềm lịch sử (05/12/2026)
├── login_app/                                 # [LEGACY] Thư mục rỗng hoàn toàn (0 tệp)
├── android/                                   # [LEGACY] Khung Android Kotlin/Gradle gắn với root pubspec
├── ios/                                       # [LEGACY] Khung iOS Runner gắn với root pubspec
├── linux/                                     # [LEGACY] Khung Linux C++ Runner gắn với root pubspec
├── macos/                                     # [LEGACY] Khung macOS Swift Runner gắn với root pubspec
├── web/                                       # [LEGACY] Khung Flutter Web gắn với root pubspec
├── windows/                                   # [LEGACY] Khung Windows C++ Runner gắn với root pubspec
│
└── myapp/                                     # [ACTIVE] THƯ MỤC HỆ THỐNG CHÍNH ĐANG VẬN HÀNH
    ├── .env                                   # Biến môi trường nhạy cảm (DB, JWT_SECRET, ADMIN_*)
    ├── .gitignore                             # Quy tắc loại trừ Git cho myapp/
    ├── docker-compose.yml                     # Orchestration 4 containers: db, backend, frontend, customer-web
    ├── README.md                              # Bản sao y hệt /README.md
    │
    ├── backups/                               # Volume gắn vào container backend (/backups)
    │   ├── restaurant_2026-12-02T08-33-45-191436Z.sql   # Bản dump MySQL cũ (schema 28 bảng)
    │   ├── restaurant_2026-12-03T09-24-08-065922Z.sql   # Bản dump MySQL cũ
    │   ├── restaurant_2026-12-05T06-36-33-993975Z.sql   # Bản dump MySQL cũ
    │   └── uploads/                           # Thư mục lưu ảnh mặt hàng tải lên (hiện đang trống 0 file)
    │
    ├── backend/                               # [APP-03] SHARED BACKEND API (Dart Shelf - Cổng 8082:8080)
    │   ├── .dockerignore                      # Loại trừ .dart_tool, target
    │   ├── Dockerfile                         # Image dart:stable + default-mysql-client
    │   ├── pubspec.yaml                       # Khai báo dependencies Backend Dart
    │   ├── pubspec.lock                       # Phiên bản khóa chính xác của Backend
    │   ├── bin/
    │   │   ├── server.dart                    # (5.905 dòng) Entrypoint, DB wrapper, 35 bảng gốc, RBAC, POS, Reports
    │   │   └── luxury_module.dart             # (2.255 dòng) Part file: 5 bảng mở rộng, Đặt bàn -> POS, Showcase, CMS
    │   └── test/
    │       ├── p0_critical_test.dart          # (415 dòng) Kiểm thử tích hợp Auth, VAT, POS Checkout, Chốt ca
    │       └── e2e_luxury_sync_test.dart      # (300 dòng) Kiểm thử E2E Đặt bàn Web -> Admin -> POS -> Liên hệ
    │
    ├── customer-web/                          # [APP-01] CUSTOMER WEBSITE ĐỘC LẬP (React 19 + TS - Cổng 8084:80)
    │   ├── .dockerignore                      # Loại trừ node_modules, dist, *.log
    │   ├── Dockerfile                         # Multi-stage node:22-alpine -> nginx:alpine
    │   ├── nginx.conf                         # Gzip, Reverse Proxy /api/* & /api/public/ws, SPA fallback
    │   ├── package.json                       # Scripts & dependencies (react, react-router-dom, lucide-react)
    │   ├── package-lock.json                  # Khóa cây phụ thuộc npm
    │   ├── tsconfig.json                      # Cấu hình TypeScript strict mode (ES2022)
    │   ├── vite.config.ts                     # Cấu hình Vite port 8084, dev proxy & manualChunks
    │   ├── index.html                         # HTML5 gốc, Google Fonts, OpenGraph, JSON-LD Restaurant Schema
    │   ├── dist/                              # Bản build production đã tách chunk
    │   └── src/
    │       ├── main.tsx                       # Bootstrap React DOM & Context Providers
    │       ├── App.tsx                        # Định tuyến 5 trang (React.lazy Suspense) & Global Drawers/Motion
    │       ├── vite-env.d.ts                  # Khai báo kiểu môi trường Vite
    │       ├── styles/
    │       │   ├── tokens.css                 # Biến CSS Design System (Chiaroscuro Obsidian, Cream, Wine, Brass)
    │       │   ├── global.css                 # Reset, Typography, Button/Form/Badge, Reveal, Drawer styles
    │       │   └── responsive.css             # Quy tắc Mobile/Tablet & Mobile Concierge Dock
    │       ├── types/
    │       │   └── models.ts                  # 20+ TypeScript interfaces ánh xạ hợp đồng REST API
    │       ├── services/
    │       │   └── api.ts                     # HTTP Fetch wrapper, X-Client-Token isolation & Public WebSocket
    │       ├── context/
    │       │   ├── StoreContext.tsx           # State cửa hàng, thực đơn, bàn, sự kiện & đồng bộ WebSocket
    │       │   ├── CartContext.tsx            # State Khay món, tính VAT/Coupon, mã đơn & mã đặt bàn phiên
    │       │   └── ToastContext.tsx           # Hệ thống thông báo nổi góc màn hình
    │       ├── components/
    │       │   ├── layout/
    │       │   │   ├── Header.tsx             # Thanh điều hướng biến đổi theo cuộn, Scroll Progress, Curtain Menu
    │       │   │   ├── Footer.tsx             # Chân trang kiến trúc & thông tin liên hệ động
    │       │   │   └── MobileBottomDock.tsx   # Thanh điều hướng 5 tác vụ dưới đáy cho Mobile
    │       │   ├── home/
    │       │   │   └── HeroSection.tsx        # Phân cảnh mở đầu toàn màn hình + Parallax + Chef Spotlight Card
    │       │   ├── menu/
    │       │   │   ├── DishDetailModal.tsx    # Ngăn kéo chi tiết món ăn, chọn ghi chú khẩu vị & gợi ý món kèm
    │       │   │   └── CartDrawer.tsx         # Ngăn kéo Khay chọn món (Đặt kèm lịch hẹn / Gọi trực tiếp tại bàn)
    │       │   ├── motion/
    │       │   │   ├── BrandPreloader.tsx     # Màn hình chờ vẽ biểu trưng ngọn lửa (1 lần/phiên)
    │       │   │   ├── CustomCursor.tsx       # Con trỏ chuột 2 lớp tương tác theo ngữ cảnh trên Desktop
    │       │   │   ├── PageTransitionShell.tsx# Hiệu ứng chuyển trang mượt & tự cuộn về đầu trang
    │       │   │   └── SmoothScrollAndOrb.tsx # Cuộn quán tính bánh xe chuột & nút tròn tiến độ cuộn
    │       │   └── ui/
    │       │       ├── MagneticButton.tsx     # Nút bấm hút từ tính theo trỏ chuột
    │       │       ├── Reveal.tsx             # IntersectionObserver Reveal, SplitTextHeading & ParallaxImage
    │       │       └── SectionHeading.tsx     # Tiêu đề chương Editorial tái sử dụng
    │       └── pages/
    │           ├── HomePage.tsx               # Trang chủ (7 chương nghệ thuật đan xen tối/kem)
    │           ├── MenuPage.tsx               # Trang thực đơn (tìm kiếm, lọc nhóm/giá/signature, chọn món)
    │           ├── ReservationPage.tsx        # Trang đặt bàn 3 bước, vé điện tử RSV-xxxx & tra cứu/hủy lịch
    │           ├── AboutPage.tsx              # Trang giới thiệu lịch sử, triết lý, đội ngũ đầu bếp, không gian
    │           └── ContactPage.tsx            # Trang liên hệ, bản đồ Vector Quận 1 & form gửi tin nhắn thật
    │
    └── frontend/                              # [APP-02] ADMIN & POS DASHBOARD ĐỘC LẬP (Flutter - Cổng 8083:80)
        ├── .dockerignore                      # Loại trừ build, test, *.sql, backup.sql
        ├── .gitignore                         # Quy tắc loại trừ Git cấp ứng dụng Flutter
        ├── .metadata                          # Metadata Flutter SDK
        ├── analysis_options.yaml              # Cấu hình flutter_lints
        ├── devtools_options.yaml              # Cấu hình Flutter DevTools
        ├── frontend.iml                       # Cấu hình module IntelliJ
        ├── Dockerfile                         # Multi-stage cirruslabs/flutter:stable -> nginx:alpine
        ├── nginx.conf                         # Reverse Proxy /api/* & /api/ws, chống cache Service Worker
        ├── pubspec.yaml                       # Khai báo dependencies Flutter Admin/POS
        ├── pubspec.lock                       # Phiên bản khóa chính xác của Flutter Admin/POS
        ├── README.md                          # Mẫu README mặc định của Flutter
        ├── backup.sql                         # [LEGACY] Tệp dump PostgreSQL 16.16 ngoại lai (UTF-16LE)
        ├── web/                               # Cấu hình Web SPA (index.html tự gỡ SW cũ, manifest.json, icons)
        ├── ios/                               # Runner iOS (AppDelegate.swift tích hợp kênh chọn ảnh PHPicker)
        ├── macos/                             # Runner macOS (MainFlutterWindow.swift tích hợp NSOpenPanel)
        ├── windows/                           # Runner Windows C++ (chưa cài đặt kênh chọn ảnh native)
        ├── lib/
        │   ├── main.dart                      # Entrypoint & GoRouter nội bộ (/login, /dashboard, /reservations, /layout...)
        │   ├── shell/
        │   │   └── app_shell.dart             # Khung giao diện Sidebar Desktop & BottomNavigationBar/Drawer Mobile
        │   ├── core/
        │   │   ├── api.dart                   # HTTP Client kèm Bearer JWT & tự đăng xuất khi 401
        │   │   ├── app_theme.dart             # Material 3 Light Bento & Botanical Emerald Theme
        │   │   ├── auth_store.dart            # Lưu phiên SharedPreferences & kiểm tra quyền đường dẫn RBAC
        │   │   ├── category_tree.dart         # Xử lý cây danh mục cha - con 2 tầng
        │   │   ├── coupon_helper.dart         # Tính toán & kiểm tra điều kiện mã giảm giá
        │   │   ├── customer_session_storage*.dart # [LEGACY SUPPORT] Lưu client_token cho trang khách cũ
        │   │   ├── design_tokens.dart         # Hệ màu, khoảng cách, bo góc, breakpoint Mobile/Tablet/Desktop
        │   │   ├── format.dart                # Định dạng tiền tệ vi_VN & ngày giờ
        │   │   ├── happy_hour_helper.dart     # Tính hiệu lực khung Giờ vàng trên client
        │   │   ├── item_note_helper.dart      # Lọc gợi ý ghi chú món theo Đồ ăn / Đồ uống / Nhóm hàng
        │   │   ├── local_image_picker*.dart   # Chọn & nén ảnh đa nền tảng (HTML5 Canvas Web / MethodChannel)
        │   │   ├── menu.dart                  # Khai báo cấu hình cột & đường dẫn cho 16 danh mục quản trị/báo cáo
        │   │   └── realtime_sync.dart         # Quản lý kết nối WebSocket /ws tự động nối lại kèm JWT
        │   ├── pages/
        │   │   ├── login_page.dart            # Màn hình đăng nhập nhân viên nội bộ
        │   │   ├── dashboard_page.dart        # Tổng quan KPI, biểu đồ doanh thu fl_chart & top món bán chạy
        │   │   ├── reservations_page.dart     # Quản lý Đặt bàn, duyệt xếp bàn & chuyển khách vào đơn POS
        │   │   ├── sale_layout_page.dart      # Màn hình Bán hàng POS 3 cột, sơ đồ bàn, tách nháp & thanh toán
        │   │   ├── crud_page.dart             # Engine bảng dữ liệu, tìm kiếm, phân trang & form CRUD động
        │   │   ├── employees_page.dart        # Quản lý tài khoản nhân sự & khóa/mở khóa nhân viên
        │   │   ├── roles_page.dart            # Ma trận bật/tắt chi tiết quyền hạn theo vai trò (RBAC)
        │   │   ├── void_reasons_page.dart     # Thùng rác Lý do xóa/trả (kiểm tra liên kết, hoàn lại, xóa vĩnh viễn)
        │   │   ├── store_settings_page.dart   # Cấu hình thông tin nhà hàng & trạng thái đóng/mở cửa
        │   │   ├── backup_page.dart           # Xuất bản sao lưu .sql & khôi phục dữ liệu MySQL
        │   │   ├── landing_page.dart          # [UNROUTED LEGACY] Cổng chào cũ (2.420 dòng - đã gỡ khỏi GoRouter)
        │   │   └── customer_home_page.dart    # [UNROUTED LEGACY] Trang khách cũ (2.585 dòng - chỉ còn dùng trong test)
        │   └── widgets/
        │       ├── confirm_dialog.dart        # Hộp thoại xác nhận cơ bản
        │       ├── data_table_page.dart       # Khung bảng dữ liệu dùng chung
        │       ├── date_range_bar.dart        # Thanh chọn nhanh kỳ báo cáo (Hôm nay, 7 ngày, Tháng này...)
        │       ├── form_dialog.dart           # Hộp thoại biểu mẫu động
        │       ├── kpi_card.dart              # Thẻ hiển thị chỉ số KPI
        │       ├── lookup_dropdown.dart       # Ô chọn khóa ngoại liên kết danh mục
        │       └── common/                    # 10 widget chuẩn hóa UI (buttons, search_bar, states, status_chip...)
        └── test/
            ├── widget_test.dart               # (2.117 dòng) Kiểm thử nghiệp vụ UI các màn hình
            └── responsive_audit_test.dart     # Kiểm thử chống tràn giao diện trên 6 kích thước màn hình
```

---

## 2. Danh Mục Toàn Bộ Các Tệp Cấu Hình Đã Kiểm Tra

| Nhóm | Tệp cấu hình | Vai trò & Ghi chú kiểm toán |
|---|---|---|
| **Hạ tầng & Môi trường** | [myapp/docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml) | Điều phối 4 container (`db`, `backend`, `frontend`, `customer-web`), cấu hình `tmpfs: /var/run/mysqld`, healthcheck MySQL và mạng `restaurant_network`. |
| **Hạ tầng & Môi trường** | [myapp/.env](file:///Users/aigen/Downloads/bai_thu-main/myapp/.env) | Chứa 7 biến môi trường: `MYSQL_ROOT_PASSWORD`, `DB_NAME`, `DB_USER`, `DB_PASS`, `JWT_SECRET`, `ADMIN_EMAIL`, `ADMIN_PASSWORD` (đã được loại trừ trong `myapp/.gitignore`). |
| **Hạ tầng & Môi trường** | [docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/docker-compose.yml) | **[Dư thừa ở Root]** Cấu hình container `flutter_sqlserver` (MS SQL 2022) chứa mật khẩu cứng `MSSQL_SA_PASSWORD` trong file YAML. |
| **Container & Proxy** | [myapp/backend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile), [.dockerignore](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/.dockerignore) | Đóng gói Dart Backend kèm `default-mysql-client` phục vụ tính năng sao lưu/khôi phục `.sql`. |
| **Container & Proxy** | [myapp/frontend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/Dockerfile), [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf), [.dockerignore](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/.dockerignore) | Build Flutter Web (`--pwa-strategy=none`), tự hủy Service Worker cũ, proxy `/api/ws` (có header `Upgrade`) đặt trước `/api/`. |
| **Container & Proxy** | [myapp/customer-web/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/Dockerfile), [nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf), [.dockerignore](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/.dockerignore) | Build Vite production, bật nén `gzip`, cache bất biến 30 ngày cho `/assets/`, proxy `/api/public/ws`, `/api/` và `/public/uploads/`. |
| **Build & Compiler** | [myapp/customer-web/package.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/package.json), [tsconfig.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/tsconfig.json), [vite.config.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/vite.config.ts) | Cấu hình TypeScript `strict: true`, target `ES2022`, tách chunk `vendor` & `icons` và dev proxy sang cổng `8082`. |
| **Build & Analyzer** | [myapp/backend/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/pubspec.yaml) | Khai báo SDK Dart `>=3.0.0 <4.0.0` và 7 gói phụ thuộc chính. *(Chưa có file `analysis_options.yaml` riêng cho `backend`)*. |
| **Build & Analyzer** | [myapp/frontend/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.yaml), [analysis_options.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/analysis_options.yaml), [manifest.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/web/manifest.json) | Khai báo SDK Dart `>=3.11.0 <4.0.0`, `flutter_lints ^6.0.0`. Tệp `web/manifest.json` vẫn giữ thông tin mặc định (`"name": "frontend"`, `"description": "A new Flutter project."`). |
| **Quản lý mã nguồn** | [.gitignore](file:///Users/aigen/Downloads/bai_thu-main/.gitignore), [myapp/.gitignore](file:///Users/aigen/Downloads/bai_thu-main/myapp/.gitignore), [.gitattributes](file:///Users/aigen/Downloads/bai_thu-main/.gitattributes) | Loại trừ `.env`, `build/`, `.dart_tool/`, `*.sql`, `backups/*.sql`. *(Lưu ý: `myapp/.gitignore` chưa có dòng loại trừ `customer-web/node_modules/` và `customer-web/dist/` rõ ràng nếu không có `.gitignore` con trong `customer-web/`)*. |


---

<!-- Nguồn thành phần 3/4: TECHNOLOGY_STACK.md -->

# TECHNOLOGY STACK — NGÔN NGỮ, FRAMEWORK & THƯ VIỆN (AUDIT GIAI ĐOẠN 1)

---

## 1. Tổng Quan Ngôn Ngữ Lập Trình & Framework Theo Từng Ứng Dụng

| Dự án con | Ngôn ngữ lập trình | Framework / Nền tảng | Runtime / Máy chủ triển khai |
|---|---|---|---|
| **APP-01: Customer Website** (`myapp/customer-web`) | **TypeScript `5.9.3`**, HTML5, CSS3 (Custom Properties) | **React `19.3.1`**, **React Router `7.18.7`**, **Vite `6.4.6`** | Build bằng **Node.js `22-alpine`** (máy host `v25.9.0`, npm `11.12.1`) → Phục vụ tĩnh & Reverse Proxy bằng **Nginx (`nginx:alpine`)** |
| **APP-02: Admin & POS Dashboard** (`myapp/frontend`) | **Dart `3.14.0`** (SDK constraint `>=3.11.0 <4.0.0`), **Swift** (iOS/macOS MethodChannel), **C++** (Windows runner) | **Flutter `3.50.1`** (Material 3) | Build bằng `ghcr.io/cirruslabs/flutter:stable` → Phục vụ SPA & Reverse Proxy bằng **Nginx (`nginx:alpine`)** |
| **APP-03: Shared Backend API** (`myapp/backend`) | **Dart `3.14.0`** (SDK constraint `>=3.0.0 <4.0.0`) | **`shelf` + `shelf_router` + `shelf_web_socket`** | Container **`dart:stable`** (tích hợp `default-mysql-client` cho `mysqldump` / `mysql` CLI) |
| **DB-01: Shared Database** (`myapp/docker-compose.yml`) | **SQL (MySQL Dialect)** | **MySQL `8.4`** (`8.4.13`, Storage Engine `InnoDB`, Charset `utf8mb4`) | Container **`mysql:8.4`** |
| **LEGACY-01/02 (Thư mục gốc `/`)** | Dart, Kotlin/Gradle, Swift, C++, T-SQL / PL-pgSQL | Flutter skeleton (không có `lib/`) + MS SQL Server `2022-latest` + Dump PostgreSQL `16.16` | **Không vận hành** (tàn dư khởi tạo ban đầu) |

---

## 2. Thư Viện & Phiên Bản Quan Trọng (Khai Báo vs. Lockfile Thực Tế)

### 2.1. APP-01 — Customer Website ([package.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/package.json) & [package-lock.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/package-lock.json))

| Tên gói thư viện | Nhóm | Phiên bản khai báo | Phiên bản thực tế (`package-lock.json`) | Mục đích sử dụng trong mã nguồn |
|---|---|---|---|---|
| `react` | Production | `^19.0.0` | **`19.3.1`** | Core UI library, Hooks, Context, `React.lazy` & `Suspense` |
| `react-dom` | Production | `^19.0.0` | **`19.3.1`** | DOM Renderer (`createRoot`) |
| `react-router-dom` | Production | `^7.2.0` | **`7.18.7`** | Điều hướng SPA 5 trang (`/`, `/menu`, `/reservation`, `/about`, `/contact`) |
| `lucide-react` | Production | `^0.475.0` | **`0.475.0`** | Hệ thống biểu tượng vector nét mảnh (tree-shaken thành chunk riêng `3.97 kB` gzip) |
| `vite` | Dev / Build | `^6.1.0` | **`6.4.6`** | Bundler ES2022, HMR & Dev Reverse Proxy |
| `@vitejs/plugin-react` | Dev / Build | `^4.3.4` | **`4.7.0`** | Biên dịch JSX/TSX & Fast Refresh |
| `typescript` | Dev / Build | `^5.7.3` | **`5.9.3`** | Kiểm tra kiểu tĩnh nghiêm ngặt (`strict: true`, `noUnusedLocals`, `noUnusedParameters`) |
| `@types/react` / `@types/react-dom` | Dev / Build | `^19.0.8` / `^19.0.3` | **`19.2.14` / `19.2.3`** | Định nghĩa kiểu TypeScript cho React 19 |

> [!TIP]
> `APP-01` tuân thủ chặt nguyên tắc tối giản phụ thuộc (chỉ **73 gói** toàn cây `node_modules`, **0 lỗ hổng bảo mật** theo `npm audit`). Toàn bộ hệ thống Animation (Smooth Scroll, Parallax, Split-Text, Reveal, Magnetic Button, Custom Cursor, Page Transition) được viết trực tiếp bằng TypeScript + Browser Web APIs (`IntersectionObserver`, `requestAnimationFrame`, CSS `translate3d`).

---

### 2.2. APP-02 — Admin & POS Dashboard ([pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.yaml) & [pubspec.lock](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/pubspec.lock))

| Tên gói thư viện | Nhóm | Phiên bản khai báo | Phiên bản thực tế (`pubspec.lock`) | Mục đích sử dụng & Nhận định kiểm toán |
|---|---|---|---|---|
| `flutter` (SDK) | Production | `sdk: flutter` | **`3.50.1`** | Framework giao diện đa nền tảng |
| `go_router` | Production | `^14.2.0` | **`14.8.1`** | Định tuyến SPA, `ShellRoute` & Redirect bảo vệ phân quyền RBAC |
| `fl_chart` | Production | `^0.69.0` | **`0.69.2`** | Vẽ biểu đồ đường doanh thu trên `DashboardPage` |
| `http` | Production | `^1.6.0` | **`1.6.0`** | Giao tiếp REST API với Shared Backend (`Api` client) |
| `web_socket_channel` | Production | `^2.4.0` | **`2.4.5`** | Kết nối kênh đồng bộ thời gian thực `/ws?token=<JWT>` (`RealtimeSync`) |
| `shared_preferences` | Production | `^2.5.6` | **`2.5.6`** | Lưu trữ JWT token, vai trò và danh sách quyền hạn nhân viên |
| `intl` | Production | `^0.20.2` | **`0.20.3`** | Định dạng tiền tệ `vi_VN` (`formatMoney`) và ngày tháng |
| `cupertino_icons` | Production | `^1.0.8` | **`1.0.9`** | Bộ icon bổ trợ kiểu iOS |
| `material_ui` | Production | `^1.1.0` | **`1.12.0`** | ⚠️ **[Phụ thuộc thừa]:** Không có bất kỳ file `.dart` nào import `package:material_ui/...`, nhưng sự hiện diện của gói này trên Flutter `3.50.1` kích hoạt `39` cảnh báo `info: deprecated_member_use` cho `package:flutter/material.dart`. |
| `flutter_lints` | Dev | `^6.0.0` | **`6.0.0`** | Bộ quy tắc phân tích tĩnh Dart/Flutter |

---

### 2.3. APP-03 — Shared Backend API ([pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/pubspec.yaml) & [pubspec.lock](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/pubspec.lock))

| Tên gói thư viện | Nhóm | Phiên bản khai báo | Phiên bản thực tế (`pubspec.lock`) | Mục đích sử dụng trong mã nguồn |
|---|---|---|---|---|
| `shelf` | Production | `^1.4.1` | **`1.4.3`** | HTTP Server core, Pipeline, Middleware (`cors`, `auth`, `logRequests`) |
| `shelf_router` | Production | `^1.1.4` | **`1.1.5`** | Định tuyến RESTful endpoints & tham số đường dẫn (`/<id>`, `/<code>`) |
| `shelf_web_socket` | Production | `^1.0.4` | **`1.0.4`** | Nâng cấp kết nối WebSocket cho `/ws` (nhân viên) và `/public/ws` (khách hàng) |
| `web_socket_channel` | Production | `^2.4.0` | **`2.4.5`** | Quản lý tập kết nối `_posClients` và `_publicClients` |
| `mysql1` | Production | `^0.23.0` | **`0.23.0`** | Driver kết nối MySQL 8.4 qua TCP (bọc trong lớp `Db` tuần tự hóa bằng hàng đợi `_tail` + tự động reconnect sau `45s` nhàn rỗi) |
| `bcrypt` | Production | `^1.1.3` | **`1.2.0`** | Băm và kiểm tra mật khẩu nhân viên (`BCrypt.hashpw`, `BCrypt.checkpw`) |
| `dart_jsonwebtoken` | Production | `^2.12.0` | **`2.17.0`** | Ký và xác thực JWT chuẩn `HS256` |

---

### 2.4. LEGACY-01 — Thư Mục Gốc Không Sử Dụng ([/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/pubspec.yaml))
- Khai báo trộn lẫn cả thư viện Frontend (`flutter`, `material_ui: 1.12.0`, `http: 1.6.0`) và Backend (`shelf: 1.4.3`, `shelf_router: 1.1.5`, `dart_odbc: 6.2.2`, `bcrypt: 1.2.0`).
- Đây là dấu vết thử nghiệm kết nối MS SQL Server qua ODBC giai đoạn đầu trước khi dự án chuyển hẳn vào thư mục `myapp/` sử dụng MySQL 8.4.


---

<!-- Nguồn thành phần 4/4: MODULE_INVENTORY.md -->

# MODULE INVENTORY — KIỂM KÊ MODULE, CHỨC NĂNG & ĐOẠN CODE CHƯA HOÀN THIỆN (AUDIT GIAI ĐOẠN 1)

---

## 1. Kiểm Kê Module Nghiệp Vụ Trên Hệ Thống Chính (`myapp/`)

### 1.1. Các Module Của APP-01: Customer Website (`myapp/customer-web` — Cổng `8084`)

| Mã Module | Tên Module & Chức năng | Các File Mã Nguồn Chính | REST / WS Endpoints Sử Dụng |
|---|---|---|---|
| **CW-01** | **Khung Điều Hướng, SEO & Preloader:** Brand Preloader 1 lần/phiên, thanh Scroll Progress, Header kính mờ ẩn/hiện theo hướng cuộn, Curtain Menu toàn màn hình, Mobile Concierge Dock 5 nút, đồng bộ tiêu đề SEO động | [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx), [Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx), [MobileBottomDock.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/MobileBottomDock.tsx), [Footer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Footer.tsx), [BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx) | `GET /public/showcase`, `WS /public/ws` |
| **CW-02** | **Trang Chủ Nghệ Thuật (7 Chương):** Hero toàn màn hình + Chef Spotlight Card, Triết lý nền kem, Lookbook món nổi bật tương tác, Câu chuyện 3 hồi sticky, Không gian theo khu vực DB, Đánh giá thực khách, Sự kiện & Lưu mã giảm giá | [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx), [HeroSection.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/home/HeroSection.tsx), [StoreContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/StoreContext.tsx) | `GET /public/showcase`, `GET /public/menu`, `GET /public/tables` |
| **CW-03** | **Thực Đơn, Tìm Kiếm, Lọc & Chi Tiết Món (Dish Atelier):** Tìm kiếm từ khóa, lọc nhóm hàng 2 tầng, lọc 4 dải giá, lọc Signature, xem băng rôn Giờ vàng, mở ngăn kéo chi tiết món chọn khẩu vị (`applicable_notes`) & gợi ý món kết hợp | [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx), [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx) | `GET /public/menu`, `GET /public/products/<id>` |
| **CW-04** | **Khay Tuyển Chọn & Đặt Món Kép:** Kiểm soát giới hạn tồn kho, tính VAT & Mã giảm giá (`coupons`), hỗ trợ 2 chế độ: (1) Đính kèm món vào phiếu Đặt bàn trước, (2) Chọn bàn trống gửi đơn gọi món trực tiếp xuống POS (`KH-xxxx`) & theo dõi trạng thái đơn | [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx), [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx) | `GET /public/tables`, `POST /public/orders`, `GET /public/orders/<id>` |
| **CW-05** | **Đặt Bàn Trực Tuyến & Tra Cứu Vé Điện Tử:** Chọn ngày, số khách, khu vực ưu tiên, kiểm tra khung giờ trống thực tế, validate thông tin khách, cấp mã `RSV-XXXXXX`, tự cập nhật khi Admin duyệt qua WebSocket, tra cứu & hủy lịch trực tuyến | [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx) | `GET /public/reservations/availability`, `POST /public/reservations`, `GET /public/reservations/<code>`, `POST /public/reservations/<code>/cancel` |
| **CW-06** | **Giới Thiệu Thương Hiệu & Đội Ngũ Đầu Bếp:** Triết lý 3 trụ cột, dòng thời gian lịch sử (`2018–2026`), hồ sơ Bếp trưởng & Sommelier, thư viện kiến trúc không gian | [AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx) | `GET /public/showcase` (lấy thông tin thương hiệu & khu vực) |
| **CW-07** | **Liên Hệ, Bản Đồ Vector & Đặt Tiệc VIP:** Thông tin địa chỉ/hotline/email/giờ mở cửa trực tiếp, bản đồ SVG Quận 1 tương tác mở Google Maps, form gửi yêu cầu liên hệ có kiểm tra dữ liệu | [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx) | `POST /public/contacts` |
| **CW-08** | **Motion & Interaction Engine:** Custom Cursor 2 lớp theo nhãn `data-cursor`, Magnetic Button, Smooth Wheel Scroll, Parallax Image, Split-Text Heading, Viewport Reveal, Page Transition & hỗ trợ `prefers-reduced-motion` | [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx), [SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx), [PageTransitionShell.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/PageTransitionShell.tsx), [MagneticButton.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/MagneticButton.tsx), [Reveal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/Reveal.tsx) | Nội bộ trình duyệt (GPU CSS + DOM APIs) |

---

### 1.2. Các Module Của APP-02: Admin & POS Dashboard (`myapp/frontend` — Cổng `8083`)

| Mã Module | Tên Module & Chức năng | Các File Mã Nguồn Chính | REST / WS Endpoints & Bảng DB Liên Quan |
|---|---|---|---|
| **AD-01** | **Xác Thực Nhân Viên, Khung AppShell & Phân Quyền (RBAC):** Đăng nhập JWT, chặn tự đăng ký, kiểm tra quyền truy cập từng route, quản lý nhân sự (thêm/sửa/khóa tài khoản) và ma trận bật/tắt quyền theo vai trò (`ADMIN`, `MANAGER`, `CASHIER`) | [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart), [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart), [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart), [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart), [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart), [roles_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/roles_page.dart) | `POST /login`, `GET /me`, `GET/POST/PUT /employees`, `CRUD /roles`, `GET/PUT /permissions` • `users`, `roles`, `permissions`, `user_roles`, `role_permissions` |
| **AD-02** | **Quản Lý Đặt Bàn & Chuyển Tiếp POS:** Thống kê KPI đặt bàn, lọc theo trạng thái/ngày/từ khóa, duyệt & xếp bàn thực tế, tạo lịch đặt qua hotline, và chuyển khách đặt bàn thẳng vào đơn phục vụ POS (`Nhận khách → Mở POS`) | [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart) | `GET/POST /reservations`, `PUT /reservations/<id>`, `POST /reservations/<id>/seat`, `WS /ws` • `reservations`, `reservation_items`, `dining_tables`, `orders` |
| **AD-03** | **Bán Hàng POS & Sơ Đồ Bàn Thời Gian Thực:** Giao diện 3 cột (Bàn – Chọn món – Hóa đơn), tách giỏ nháp theo từng bàn, nhận đơn khách tại bàn, gộp món gọi thêm, tính VAT/Giờ vàng/Coupon, thanh toán gộp cả bàn & bố trí nút bán nhanh | [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart), [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart) | `POST /orders`, `POST /orders/<id>/checkout`, `POST /tables/<id>/checkout`, `CRUD /layout`, `PUT /layout/reorder`, `PUT /tables/<id>/status` • `orders`, `order_items`, `payments`, `sale_screen_layout`, `inventory_transactions` |
| **AD-04** | **Quản Trị Danh Mục Hàng Hóa, Bàn, Thuế & Khuyến Mãi:** 12 danh mục CRUD dùng chung (Mặt hàng kèm upload ảnh & kiểm soát tồn kho, Nhóm hàng cha-con 2 cấp, Loại thuế, Khu vực, Bàn ăn, Gia vị, Ghi chú món ăn, Giờ vàng, Mã giảm giá, Khách hàng, Hình thức thanh toán, Thiết bị) | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart), [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart), [category_tree.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/category_tree.dart), [local_image_picker.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/local_image_picker.dart) | `CRUD /products`, `/categories`, `/tax-rates`, `/areas`, `/tables`, `/spices`, `/item-notes`, `/happy-hours`, `/coupons`, `/customers`, `/payment-methods`, `/devices`, `POST /uploads/image` |
| **AD-05** | **Quản Trị Nội Dung Customer Website (CMS & CRM):** Quản lý Ưu đãi & Sự kiện (`/events`), duyệt Đánh giá thực khách (`/reviews`) và xử lý Hộp thư Liên hệ (`/contacts`) đồng bộ ra Customer Website | [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L156-L202), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `CRUD /events`, `/reviews`, `/contacts` • `culinary_events`, `customer_reviews`, `contact_messages` |
| **AD-06** | **Tổng Quan Kinh Doanh & Báo Cáo Đối Soát:** Dashboard 4 thẻ KPI + biểu đồ doanh thu ngày + Top món bán chạy + Lọc kỳ báo cáo; 4 bảng báo cáo (`Đơn bán`, `Lịch sử thanh toán`, `Tổng kết theo khoảng`, `Tổng kết tháng`) | [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart), [date_range_bar.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/date_range_bar.dart), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) | `GET /dashboard/summary`, `GET /reports/orders`, `GET /reports/payments`, `GET /reports/range`, `GET /reports/monthly` |
| **AD-07** | **Thùng Rác Xóa Mềm, Cấu Hình Quán & Sao Lưu SQL:** Xóa mềm kèm lý do, kiểm tra liên kết dữ liệu trước khi xóa vĩnh viễn hoặc khôi phục; cấu hình thông tin cửa hàng; xuất/nạp bản sao lưu MySQL `.sql` | [void_reasons_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/void_reasons_page.dart), [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart), [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart) | `GET /void-reasons`, `GET /void-reasons/<id>/relations`, `POST /void-reasons/<id>/restore`, `DELETE /void-reasons/<id>`, `GET/PUT /settings`, `GET/POST /backups`, `POST /backups/restore` |

---

## 2. Đối Chiếu Toàn Bộ 40 Bảng MySQL (`restaurant_pos`) Theo Mức Độ Tích Hợp

| Trạng thái tích hợp | Số bảng | Danh sách bảng trong MySQL 8.4 | Ghi chú kiểm toán |
|---|---|---|---|
| **Tích hợp đầy đủ E2E (DB ↔ Backend API ↔ UI)** | **31 bảng** | `users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `categories`, `products`, `tax_rates`, `spices`, `item_notes`, `happy_hours`, `happy_hour_products`, `coupons`, `coupon_usages`, `table_areas`, `dining_tables`, `sale_screen_layout`, `customers`, `reservations`, `reservation_items`, `orders`, `order_items`, `payment_methods`, `payments`, `store_settings`, `deleted_records`, `backup_logs`, `devices`, `contact_messages`, `customer_reviews`, `culinary_events` | Có đầy đủ câu lệnh đọc/ghi trên Backend và giao diện tương tác trên Customer Website và/hoặc Admin Dashboard. |
| **Đã có Logic Backend nhưng chưa có màn hình xem/thao tác riêng trên UI** | **4 bảng** | `work_sessions`, `inventory_transactions`, `activity_logs`, `product_images` | - `work_sessions`: Backend đã có `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2227-L2330)), nhưng Frontend POS chưa có màn hình Mở/Đóng ca.<br>- `inventory_transactions` & `activity_logs`: Backend tự động ghi log khi đặt món/thanh toán, chưa có màn hình tra cứu thẻ kho/nhật ký trên Admin.<br>- `product_images`: `GET /public/products/<id>` có đọc thư viện ảnh phụ, nhưng Admin hiện chỉ lưu 1 ảnh chính vào `products.image_url`. |
| **Bảng khởi tạo sẵn cho mở rộng POS nâng cao (Chưa có API/UI nghiệp vụ)** | **5 bảng** | `order_item_voids`, `refunds`, `product_spices`, `void_reasons`, `schema_versions` | - `order_item_voids` & `refunds`: Phục vụ nghiệp vụ hủy món lẻ sau khi báo bếp và hoàn tiền hóa đơn POS tương lai.<br>- `product_spices`: Bảng nối món ăn – gia vị phụ thu chưa sử dụng.<br>- `void_reasons`: Không còn dùng trực tiếp vì mục `/void-reasons` đã chuyển sang đọc bảng thùng rác `deleted_records`.<br>- `schema_versions`: Bảng rỗng chưa ghi dữ liệu. |

---

## 3. Phát Hiện TODO, FIXME, Stub, Mã Nguồn Dư Thừa & Điểm Chưa Đồng Bộ

> [!WARNING]
> Theo **Quy tắc 10** (*Phân biệt chức năng chưa được yêu cầu với chức năng bị thiếu/chưa hoàn thiện*), bảng dưới đây phân loại rõ bản chất của từng hạng mục phát hiện khi đọc trực tiếp mã nguồn:

| STT | Phân loại | Vị trí File & Dòng Code | Chi tiết phát hiện bằng chứng thực tế |
|---|---|---|---|
| **1** | **Mã nguồn cũ không còn định tuyến (Dead / Unrouted UI Code)** | [landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart) (`2.420` dòng), [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart) (`2.585` dòng), `customer_session_storage*.dart` (`217` dòng) | Sau khi tách `myapp/customer-web` thành Frontend khách hàng độc lập và gỡ route `/`, `/customer` khỏi [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart), hơn **5.200 dòng code** giao diện khách hàng cũ vẫn nằm trong `myapp/frontend/lib/` (hiện chỉ còn được import trực tiếp bởi bộ test cũ `widget_test.dart` và `responsive_audit_test.dart`). |
| **2** | **Thiếu ô cấu hình trên Admin UI so với Backend API** | [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart#L20-L28) vs [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4591-L4601) | Backend `PUT /settings` và Customer Website đều hỗ trợ 2 trường thương hiệu mới là `tagline` (khẩu hiệu) và `opening_hours` (khung giờ mở cửa), nhưng màn hình `StoreSettingsPage` trên Admin vẫn chỉ hiển thị 7 trường cũ, chưa thêm ô nhập cho `tagline` và `opening_hours`. |
| **3** | **Thiếu cột cấu hình trên Admin CRUD so với Schema mới** | [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L55-L59) vs [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3433-L3439) | Backend `CRUD /areas` và bảng `table_areas` hỗ trợ `ambiance_tag` và `image_url` (hiển thị ngoài Trang chủ Customer Website), nhưng cấu hình `MenuItem('Khu vực', '/areas', ...)` trong `menu.dart` mới khai báo `area_name` và `description`, chưa khai báo cột `ambiance_tag` và `image_url`. Tương tự, mục `Hộp thư liên hệ` (`/contacts`) đặt `editable: false` trên các trường thông tin người gửi, nhưng `CrudPage` mặc định vẫn hiển thị nút `Thêm mới` ở góc trên nếu tài khoản có quyền `contacts.write`. |
| **4** | **Platform Stub chưa cài đặt cho Windows Native** | [local_image_picker_stub.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/local_image_picker_stub.dart#L4-L25) | Tính năng chọn ảnh từ máy trên `APP-02` đã có code Web (`local_image_picker_web.dart`) và Swift cho iOS/macOS (`AppDelegate.swift`, `MainFlutterWindow.swift`), nhưng thư mục `myapp/frontend/windows/runner/` chưa đăng ký `MethodChannel('app.pos/local_image_picker')` nên nếu chạy bản `.exe` Windows sẽ rơi vào nhánh `MissingPluginException`. *(Không ảnh hưởng tới bản Web Docker hiện tại)*. |
| **5** | **Chức năng mở rộng POS tương lai (Chưa yêu cầu ở phạm vi hiện tại)** | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2227-L2330), các bảng `work_sessions`, `order_item_voids`, `refunds`, `devices` | Các nghiệp vụ POS chuyên sâu (Mở/chốt ca tiền mặt trên UI, Màn hình hiển thị bếp KDS, Hủy món lẻ sau khi lưu, Hoàn tiền hóa đơn, In máy in nhiệt ESC/POS qua LAN) mới dừng ở tầng bảng CSDL hoặc API chờ mở rộng POS giai đoạn tương lai theo định hướng đề bài. |
| **6** | **TODO mặc định & Tàn dư dự án cũ ở thư mục gốc** | [build.gradle.kts](file:///Users/aigen/Downloads/bai_thu-main/android/app/build.gradle.kts#L18), [docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/docker-compose.yml), [pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/pubspec.yaml), [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql) | Có **4 dòng `TODO`** mặc định của template Flutter trong thư mục gốc `/android`, `/linux`, `/windows` (không thuộc `myapp/`); thư mục rỗng `/login_app/`; file `/docker-compose.yml` chứa mật khẩu SA cứng của MS SQL; file `myapp/frontend/backup.sql` là bản dump PostgreSQL 16 ngoại lai; và gói thừa `material_ui` trong `myapp/frontend/pubspec.yaml`. |
| **7** | **Tài liệu hướng dẫn chưa cập nhật theo kiến trúc 2 Frontend** | [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md), [myapp/README.md](file:///Users/aigen/Downloads/bai_thu-main/myapp/README.md), [manifest.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/web/manifest.json) | Hai file `README.md` vẫn mô tả kiến trúc 1 Frontend cũ trên cổng `8083` và hướng dẫn chạy Android Emulator (dù `myapp/frontend` không có thư mục `android/`), chưa bổ sung hướng dẫn cho `myapp/customer-web` ở cổng `8084`. |


---
