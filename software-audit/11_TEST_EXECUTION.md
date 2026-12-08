# 11_TEST_EXECUTION — KẾ HOẠCH, KỊCH BẢN & BÁO CÁO THỰC THI KIỂM THỬ TỔNG HỢP (GIAI ĐOẠN 11)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 11 (Phủ đủ 10 loại hình kiểm thử: Type Check, Static Analysis, Lint, Build Test, Unit/Widget Test `26/26 PASS`, Integration liên module, API Error/Fault, Mất kết nối TCP/WS/WAN, Chịu tải 30 luồng và 16 bài Kiểm thử Hồi quy lịch sử).

---

<!-- Nguồn thành phần 1/4: TEST_PLAN.md -->

# TEST PLAN — KẾ HOẠCH KIỂM THỬ PHẦN MỀM TỔNG HỢP (GIAI ĐOẠN 11)

> [!IMPORTANT]
> Kế hoạch kiểm thử tổng hợp này được thiết kế dựa trên kết quả phát hiện của 10 giai đoạn kiểm toán trước đó cho hệ thống **Restaurant Management System — *"L'Âme & Lửa"*** (Kiến trúc **2 Frontend độc lập + 1 Shared Backend REST/WebSocket + 1 Shared MySQL 8.4**), bao phủ đủ **10 loại hình kiểm thử** và **5 nhóm rủi ro tương tác đặc biệt** trong điều kiện bảo toàn tuyệt đối mã nguồn và dữ liệu Database đang chạy.

---

## 1. Mục tiêu & Phạm vi Kiểm thử Tổng hợp

```mermaid
flowchart TD
    S["10 Loại hình Kiểm thử Giai đoạn 11"] --> G1["1. Chất lượng Mã tĩnh & Đóng gói\nStatic Analysis • Lint • Type Check • Build Test"]
    S --> G2["2. Kiểm thử Đơn vị & Giao diện Cô lập\nUnit Test • Widget Test • 5-Viewport Responsive Test"]
    S --> G3["3. Kiểm thử Tích hợp & Hợp đồng Mạng\nAPI Test (118 REST + 2 WS) • Cross-Module Integration"]
    S --> G4["4. Nghiệp vụ Đầu–Cuối, Chịu lỗi & Hồi quy\nE2E Flows • Fault/Disconnection • Concurrency • Regression"]
```

### 1.1. Các Hệ thống & Công cụ Kiểm thử trong Phạm vi
1. **`APP-01` — Customer Website (`myapp/customer-web`, `http://localhost:8084`):**
   - Toolchain: `Node.js v25.9.0`, `npm 11.12.1`, `TypeScript 5.9.3` (`tsc --noEmit`), `Vite 6.4.6` (`vite build`), Chromium Live Webview (`5` viewports).
2. **`APP-02` — Admin & POS Dashboard (`myapp/frontend`, `http://localhost:8083`):**
   - Toolchain: `Flutter 3.50.1` (`Dart 3.14.0`), `flutter_test` (`widget_test.dart` & `responsive_audit_test.dart`), `flutter_lints ^6.0.0` (`flutter analyze`), `flutter build web --release`, Chromium Live Webview.
3. **`APP-03` — Shared Backend API (`myapp/backend`, `http://127.0.0.1:8082 -> :8080`):**
   - Toolchain: `Dart 3.14.0` (`dart analyze`, `dart compile kernel`), Python HTTP/Socket/ThreadPool Test Harnesses.
4. **`DB-01` — Shared MySQL Database (`restaurant_mysql`, `127.0.0.1:3308 -> :3306`, schema `restaurant_pos`):**
   - Toolchain: MySQL `8.4.13` Read-Only Integrity, Reconciliation & Pre/Post Row-Count Invariance Verification (`40` bảng).

---

## 2. Chiến lược Thực thi 10 Loại Hình Kiểm Thử

| # | Loại hình Kiểm thử | Phạm vi & Phương pháp Thực thi | Công cụ / Môi trường | Quy tắc Đánh giá (`PASS` / `FAIL` / `BLOCKED` / `NOT RUN`) |
| :---: | :--- | :--- | :--- | :--- |
| **1** | **Unit & Widget Test** | Kiểm tra logic component/widget cô lập bằng `MockClient` & kiểm kê độ phủ unit test của từng dự án con. | `flutter test --no-pub` | Đánh dấu `NOT RUN` đối với dự án con chưa cài đặt test runner (`customer-web`) hoặc chưa có unit test tách rời DB (`backend`). |
| **2** | **Integration Test** | Kiểm tra tương tác xuyên module: Đặt bàn ↔ POS ↔ Thanh toán; Thùng rác ↔ Ràng buộc FK; MySQL `TEXT`/`DECIMAL` ↔ Dart JSON ↔ UI; Nginx Proxy ↔ Shelf. | Live Docker Stack + Read-Only SQL | Các bộ test ghi trực tiếp vào DB sống ([p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart), [e2e_luxury_sync_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/e2e_luxury_sync_test.dart)) được ghi nhận `BLOCKED` theo Quy tắc số 5. |
| **3** | **API Test** | Kiểm thử hợp đồng `120` route handlers (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`, `OPTIONS`, `WS`) trên dữ liệu hợp lệ, sai định dạng (`400`), thiếu/hết hạn/giả mạo JWT (`401`), vượt quyền (`403`), không tồn tại (`404`) và lỗi server (`500`). | `stage6_safe_api_audit.py` (`111` requests) | `PASS` khi đúng cả HTTP status, Content-Type JSON, CORS header và `0` ghi nhầm DB. |
| **4** | **End-to-End (E2E) Test** | Kiểm thử `18` hành trình thực khách & nhân viên xuyên suốt 2 Frontend, WebSocket `HTTP 101` và đối soát doanh thu `VND` với MySQL. | `stage8_e2e_runner.py` + Forensic DB | `FAIL` nếu luồng bị đứt trạng thái ở bất kỳ điểm chuyển giao nào giữa 2 Frontend và Backend. |
| **5** | **Regression Test** | Kiểm tra tái phát trên toàn bộ **16 mã lỗi lịch sử đã vá trong kho mã** (`CRIT-01..03`, `HIGH-05`, `BUG-01..31`) và thiết lập bộ mốc hồi quy cho các lỗi mới. | `stage11_master_test_runner.py` | Phát hiện chính xác các bản vá cũ bị thủng hoặc vá chưa triệt để. |
| **6** | **Responsive Test** | Kiểm tra hiển thị, tràn ngang, cắt cột bảng, vùng chạm `< 44px` và chồng lấp lớp nổi ở đủ 5 kích thước: `1440px`, `1280px`, `768px`, `390px`, `360px`. | Chromium Browser Subagent + `responsive_audit_test.dart` | Đối chiếu kết quả giữa môi trường giả lập `flutter test` và trình duyệt thực tế. |
| **7** | **Build Test** | Biên dịch sạch cả 3 ứng dụng sang thư mục tạm ngoài workspace (`scratch/`) để kiểm chứng khả năng đóng gói Production. | `vite build`, `flutter build web --release`, `dart compile kernel` | `PASS` khi exit code `= 0` và sinh đủ tạo phẩm đóng gói hợp lệ. |
| **8** | **Static Analysis** | Phân tích cây cú pháp AST, phát hiện lỗi tiềm ẩn, API deprecated và dead code. | `dart analyze`, `flutter analyze`, `tsc --noEmit` | Ghi nhận chính xác cả mức `error`, `warning` và `info` (exit code `!= 0`). |
| **9** | **Lint** | Kiểm tra tuân thủ quy chuẩn mã nguồn (`flutter_lints`, ESLint, Dart `lints`). | `flutter analyze` / Kiểm tra cấu hình | Ghi rõ `NOT RUN (NOT CONFIGURED)` nếu dự án thiếu bộ cấu hình linter. |
| **10** | **Type Check** | Kiểm tra an toàn kiểu tĩnh TypeScript (`strict: true`) và Dart Sound Null Safety (`3.14.0`). | `npm run typecheck`, `dart analyze` | Đối chiếu thêm các lỗi mất kiểu động (`Map<String, dynamic>`, `Blob`) lúc runtime. |

---

## 3. Thiết kế Kiểm thử 5 Vùng Rủi ro Tương tác Đặc biệt

1. **Tương tác Liên Module (`Cross-Module Interactions`):**
   - `Reservations` ↔ `POS Orders` ↔ `Checkout Payments` ↔ `Customer Order Tracking`.
   - `Soft-Delete (crud DELETE)` ↔ `Trash (deleted_records)` ↔ `UNIQUE Constraints` & `Foreign Key Relations`.
   - `Dynamic RBAC (role_permissions)` ↔ `Hardcoded POS Order/Checkout/Table Handlers`.
2. **Đồng bộ Kiểu Dữ liệu 3 Tầng (`Frontend ↔ Backend ↔ MySQL`):**
   - Chuỗi tiếng Việt cột `TEXT` (`MySQL utf8mb4` → `mysql1 Blob` → `dart:convert jsonEncode` → `Flutter StoreSettingsPage`).
   - Kiểu tiền tệ `DECIMAL(15,2)` & cờ `TINYINT(1)` (`0/1` vs `String` vs `num`/`bool`).
   - Nguồn đơn `orders.order_source` & `cashier_id` khi truyền từ Customer Web sang báo cáo Admin.
3. **Tình huống Lỗi & Dữ liệu Hỏng (`Fault & Error Conditions`):**
   - Chuỗi JSON bị cắt cụt giữa chừng; sai kiểu gốc JSON (gửi chuỗi/mảng thay vì Object); cập nhật ID không tồn tại (`999999`); token hết hạn/sai chữ ký/`alg:none`.
4. **Mất Kết nối & Khôi phục (`Disconnection & Offline Resilience`):**
   - Đứt kết nối TCP đột ngột khi đang truyền dở HTTP body (`Half-Open Socket Drop`); đóng/rớt kết nối WebSocket đột ngột; kiểm tra timeout `AbortController` phía Client và khả năng vận hành POS trong mạng LAN nội bộ khi mất Internet WAN.
5. **Xử lý Đồng thời (`Concurrency Testing`):**
   - Bắn đồng thời `30` luồng kết nối hỗn hợp xuyên qua cả 2 cổng Nginx (`:8084`, `:8083`) xuống hàng đợi kết nối đơn `Db._tail` của Backend và đo phân phối độ trễ `min / p50 / p95 / max`.

---

## 4. Điều kiện Ràng buộc Kiểm toán & Tiêu chuẩn Bảo toàn Hệ thống

- **Không sửa đổi mã nguồn (`0` file thay đổi trong `git status --short`).**
- **Không biến đổi dữ liệu MySQL (`0` chênh lệch bản ghi trước và sau trên toàn bộ các bảng).**
- **Không làm ngưng trệ dịch vụ:** Không chạy lệnh `docker stop/kill` hay flood làm treo container đang chạy; mô phỏng ngắt kết nối an toàn từ phía socket client và kiểm toán cơ chế reconnect trong mã nguồn.


---

<!-- Nguồn thành phần 2/4: TEST_CASES.md -->

# TEST CASES — DANH MỤC KỊCH BẢN KIỂM THỬ CHI TIẾT (GIAI ĐOẠN 11)

> [!IMPORTANT]
> Danh mục này quy chuẩn hóa **50 Test Cases trọng tâm** đại diện cho đủ **10 loại hình kiểm thử** và **5 vùng rủi ro tương tác đặc biệt** (tổng hợp từ hơn `185` lượt kiểm chứng tự động và trình duyệt thực tế đã chạy). Tuyệt đối không có kết quả giả định: mọi trạng thái `PASS`, `FAIL`, `BLOCKED`, `NOT RUN` đều kèm theo bằng chứng thực thi thật.

---

## 1. Nhóm Kiểm thử Mã tĩnh, Kiểu dữ liệu, Lint & Biên dịch Đóng gói (`TC-QA-01` → `TC-QA-09`)

| Mã TC | Loại | Điều kiện Kiểm thử | Các bước Thực hiện | Expected Result | Actual Result | Trạng thái | Bằng chứng |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **TC-QA-01** | Type Check | `myapp/customer-web`, `tsconfig.json` (`strict: true`) | Chạy `npm run typecheck` (`tsc --noEmit`) | Exit `0`, `0` lỗi kiểu TypeScript | Exit `0`, `0` lỗi trên toàn bộ `src/` | **PASS** | CLI `tsc --noEmit` (`0` errors) |
| **TC-QA-02** | Static Analysis | `myapp/backend`, Dart SDK `3.14.0` | Chạy `dart analyze` tại `myapp/backend` | Exit `0`, `0` lỗi cú pháp/kiểu trên `server.dart` & `luxury_module.dart` | Exit `0`: `Analyzing backend... No issues found!` | **PASS** | CLI `dart analyze` (`8,160` LOC) |
| **TC-QA-03** | Static Analysis & Lint | `myapp/frontend`, Flutter `3.50.1`, `flutter_lints ^6.0.0` | Chạy `flutter analyze --no-pub` | Exit `0`, `0` lỗi & `0` cảnh báo lint | **Exit `1` — `39` issues mức `info`:** `38` `deprecated_member_use` (`package:flutter/material.dart` trên Flutter `3.50.1`) + `1` `prefer_interpolation_to_compose_strings` tại `reservations_page.dart:779:45` | **FAIL (LINT)** | Log `flutter analyze` (`1.3s`, `39 issues`) |
| **TC-QA-04** | Lint | `myapp/customer-web` (`package.json`) | Kiểm tra và chạy cấu hình ESLint | Có script `lint` và chạy đạt `0` cảnh báo | Dự án chưa cài đặt ESLint và không có tệp cấu hình `eslint.config.*` | **NOT RUN** | [package.json](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/package.json#L6-L11) *(Thiếu cấu hình Lint)* |
| **TC-QA-05** | Lint | `myapp/backend` (`pubspec.yaml`) | Kiểm tra cấu hình `analysis_options.yaml` / gói `lints` | Áp dụng bộ quy tắc `package:lints/recommended.yaml` | Chưa có tệp `analysis_options.yaml` trong `myapp/backend` | **NOT RUN** | [backend/pubspec.yaml](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/pubspec.yaml) *(Thiếu cấu hình Lint)* |
| **TC-QA-06** | Build Test | `myapp/customer-web`, Vite `6.4.6` | Chạy `npx vite build --outDir .../scratch/customer_web_dist` | Biên dịch thành công bundle Production | Exit `0` trong **`1.29s`**, biến đổi `1,626` modules, tách `9` chunks (`index.js` `95.56 kB` gzip + 4 lazy page chunks) | **PASS** | Output `vite build` (`1.29s`) |
| **TC-QA-07** | Build Test | `myapp/frontend`, Flutter `3.50.1` | Chạy `flutter build web --release --no-pub -o .../scratch/flutter_web_dist` | Biên dịch thành công bản Web Release | Exit `0` trong **`23.6s`**, `Wasm dry run succeeded`, tree-shake `MaterialIcons` giảm `98.5%` | **PASS** | Output `flutter build web` (`task-787`) |
| **TC-QA-08** | Build Test | `myapp/backend`, Dart `3.14.0` | Chạy `dart compile kernel bin/server.dart -o .../scratch/server.dill` | Biên dịch sạch ra nhân thực thi `.dill` | Exit `0`, sinh tệp `server.dill` hợp lệ | **PASS** | CLI `dart compile kernel` |
| **TC-QA-09** | Security Hygiene | Kho Git gốc `/Users/aigen/Downloads/bai_thu-main` | Chạy `git ls-files` kiểm tra tệp nhạy cảm (`.sql`, `.env`) | `0` tệp sao lưu Database hoặc secret trong Git | Phát hiện **`4` tệp `.sql` chứa dữ liệu khách hàng & hash mật khẩu** vẫn nằm trong Git index! | **FAIL** | `git ls-files` (`REG-BUG-31`) |

---

## 2. Nhóm Unit Test & Widget Test (`TC-UNIT-01` → `TC-UNIT-07`)

| Mã TC | Loại | Điều kiện Kiểm thử | Các bước Thực hiện | Expected Result | Actual Result | Trạng thái | Bằng chứng |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **TC-UNIT-01** | Widget Test | `MockClient`, màn hình `375×812` & `1280×800` | Chạy các test `DashboardPage` trong [widget_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/widget_test.dart#L241-L673) | Hiển thị đủ KPI, biểu đồ, đổi bộ lọc ngày và hiện `AppErrorState` khi lỗi mạng | Tất cả assertions đều khớp, `takeException() == null` | **PASS** | `flutter test --no-pub` (`task-778`) |
| **TC-UNIT-02** | Widget Test | `MockClient`, bàn phím ảo iOS `bottom: 336` | Mở/đóng nhanh Dialog *Thêm nhân viên* khi bàn phím đang thu dần (`#L345-L413`) | Không văng lỗi `TextEditingController disposed` | Đóng/mở và submit an toàn không lỗi | **PASS** | `flutter test --no-pub` (`+5`) |
| **TC-UNIT-03** | Widget Test | `MockClient`, màn hình `360×780` | Kiểm thử `CrudPage` (`/tables`, `/products`), `SaleLayoutPage`, `VoidReasonsPage`, `HappyHour` | Render thẻ, lọc trạng thái, tính giá Giờ vàng và hoàn lại mục xóa đúng | Đạt toàn bộ `20/20` kịch bản trong `widget_test.dart` | **PASS** | `flutter test --no-pub` (`+26 All tests passed!`) |
| **TC-UNIT-04** | Widget Responsive | `MockClient`, `6` mốc `360px..1280px` | Chạy [responsive_audit_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/responsive_audit_test.dart#L183-L303) | Không phát sinh `RenderFlex overflow` | `6/6` nhóm viewport `PASS` *(Lưu ý: `SingleChildScrollView` che khuất lỗi cắt cột `Actions` thực tế trên `/products`!)* | **PASS (LIMITED)** | `flutter test` vs Live Browser Stage 10 |
| **TC-UNIT-05** | Widget Test | `ReservationsPage` (`myapp/frontend/test/`) | Kiểm tra độ phủ unit/widget test cho trang Điều phối Đặt bàn mới | Có kịch bản kiểm thử duyệt bàn & nhận khách sang POS | Chưa có bất kỳ test nào cho `ReservationsPage` trong `frontend/test/` | **NOT RUN** | Quét `myapp/frontend/test/` (`0` references) |
| **TC-UNIT-06** | Unit Test | `myapp/customer-web` (`CartContext`, `api.ts`) | Chạy bộ unit test cho logic tính giỏ hàng, thuế & coupon | Có Vitest/Jest kiểm chứng `addItem`, `evaluateDiscount` | Chưa xây dựng unit test cho `customer-web` | **NOT RUN** | `myapp/customer-web/package.json` |
| **TC-UNIT-07** | Unit Test | `myapp/backend` (`_evaluateHappyHours`, `_computeReservationAvailability`) | Chạy unit test cô lập không phụ thuộc MySQL | Kiểm chứng riêng các hàm tính toán thuần | Chưa tách hàm khỏi `server.dart` để viết unit test độc lập | **NOT RUN** | `myapp/backend/test/` (chỉ có 2 file E2E DB) |

---

## 3. Nhóm Integration Test & Tương tác Liên Module (`TC-INT-01` → `TC-INT-08`)

| Mã TC | Loại | Điều kiện Kiểm thử | Các bước Thực hiện | Expected Result | Actual Result | Trạng thái | Bằng chứng |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **TC-INT-01** | Integration | Container đang chạy (`:8083`, `:8082`, `:3308`) | Admin gọi `GET /api/settings` đọc bảng `store_settings` có cột `TEXT` tiếng Việt | Backend serialize sang JSON `200 OK` hiển thị lên `StoreSettingsPage` | **Crash `HTTP 500`** (`Instance of 'Blob'`), làm trống toàn bộ form Cài đặt trên Admin! | **FAIL** | `INT-XMOD-03` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584)) |
| **TC-INT-02** | Integration | Hồ sơ giao dịch thật `RSV-531075` ↔ đơn `POS-RSV-420639` (`order_id=51`) | Đối chiếu trạng thái `reservations`, `orders`, `payments` và tra cứu từ Customer Web sau khi đơn đã thanh toán | `RSV-531075` chuyển `COMPLETED` và khách xem được hóa đơn `POS-RSV-420639` | Đơn `#51` đã `COMPLETED` nhưng **`RSV-531075` bị kẹt ở `SEATED`**, đồng thời `client_token = NULL` khiến khách xem hóa đơn bị chặn **`403`**! | **FAIL** | `INT-XMOD-01` (`stage11_master_results.json`) |
| **TC-INT-03** | Integration | `23` đơn khách đặt từ Customer Web (`KH-...`) trong MySQL | Kiểm tra cột `order_source` và `cashier_id` truyền từ `POST /public/orders` sang báo cáo Admin | `order_source = 'CUSTOMER_WEB'`, tách biệt khỏi thu ngân quầy | **`23/23` đơn `KH-*` bị lưu `order_source = 'POS'`** và gán `cashier_id = 1` (Admin) | **FAIL** | `INT-XMOD-04` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5632-L5647)) |
| **TC-INT-04** | Integration | Bản ghi xóa mềm `trash_id = 18` (`happy_hours #2`) | Gọi `GET /api/void-reasons` và `GET /api/void-reasons/18/relations` | Trả đúng bản ghi trong `deleted_records` kèm danh sách ràng buộc | `HTTP 200`, khớp 1-1 với dòng `deleted_at IS NOT NULL` trong `happy_hours` *(nhưng code chưa quét bảng `reservations` khi xóa bàn/món)* | **PASS (PARTIAL)** | `INT-XMOD-02` |
| **TC-INT-05** | Integration | Cổng Nginx `:8084` và `:8083` tới Backend `:8080` | Thực hiện bắt tay WebSocket Upgrade trên `/api/public/ws` và `/api/ws?token=<jwt>` | Cả 2 kênh nâng cấp thành công `101`, chặn `401` nếu `/api/ws` thiếu token | `:8084/api/public/ws -> 101` (`1.0ms`); `:8083/api/ws -> 401`; `:8083/api/ws?token=... -> 101` (`1.1ms`) | **PASS** | `stage8_e2e_results.json` |
| **TC-INT-06** | Integration | Cổng công khai Customer `:8084` | Gọi thử endpoint nội bộ `GET http://127.0.0.1:8084/api/employees` | Nginx cổng khách hàng phải chặn `404` đối với API ngoài `/api/public/*` | Proxy chuyển tiếp thẳng vào Backend Admin (trả JSON `401` của Shelf) | **FAIL (SEC)** | `SEC-02` ([customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L26)) |
| **TC-INT-07** | Integration (Write) | Bộ test có sẵn [p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart) | Yêu cầu thực thi trực tiếp trên MySQL `restaurant_pos` | Cần schema test tách biệt để không ghi/xóa dữ liệu thật | Không chạy trực tiếp vì script thực hiện `INSERT`/`UPDATE`/`DELETE` thẳng trên `restaurant_pos` (vi phạm Quy tắc số 5) | **BLOCKED** | Quy tắc Kiểm toán số 5 (`dart analyze` đạt `PASS`) |
| **TC-INT-08** | Integration (Write) | Bộ test có sẵn [e2e_luxury_sync_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/e2e_luxury_sync_test.dart) | Yêu cầu thực thi trực tiếp trên Backend `:8080` | Cần môi trường DB test tách biệt | Không chạy trực tiếp vì script sinh phiếu đặt bàn, đơn POS, thanh toán và tin nhắn liên hệ mới vào DB đang kiểm toán | **BLOCKED** | Quy tắc Kiểm toán số 5 (`dart analyze` đạt `PASS`) |

---

## 4. Nhóm API Test, Xử lý Lỗi, Mất Kết nối & Đồng thời (`TC-API-01` → `TC-NET-04`)

| Mã TC | Loại | Điều kiện Kiểm thử | Các bước Thực hiện | Expected Result | Actual Result | Trạng thái | Bằng chứng |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **TC-API-01** | API Read | `43` endpoints `GET` (Public + 16 CRUD + Reports/Admin) | Gọi toàn bộ `GET` hợp lệ kèm Admin JWT | Trả `200 OK` JSON chuẩn (hoặc `404` hợp lệ cho `/sessions/current` chưa mở ca) | `42/43` đạt chuẩn; duy nhất **`GET /settings` lỗi `500`** | **FAIL (1/43)** | `stage6_api_test_results.json` |
| **TC-API-02** | API Auth `401` | Token rỗng, hết hạn, sai chữ ký, `alg:none`, sai prefix, `user_id=999999` | Gửi `15` requests kiểm thử xác thực | Từ chối `100%` với `HTTP 401` JSON | **`15 / 15` trả `HTTP 401`** | **PASS** | `AUTH-05`..`AUTH-11` |
| **TC-API-03** | API RBAC `403` | Token `MANAGER (#2)` + giả mạo claim `role:"ADMIN"` + khách thiếu `client_token` | Gọi `/employees`, `/backups`, `/permissions`, `PUT /settings`, `/public/orders/...` | Chặn `100%` với `HTTP 403` | **`11 / 11` kịch bản chặn đúng `403`** *(nhưng code `/orders` & `/checkout` bypass `role_permissions`)* | **PARTIAL** | `stage9_security_results.json` |
| **TC-API-04** | API Validation | `26` payloads sai kiểu, âm, rỗng, path traversal, JSON cắt cụt (`ERR-01`, `ERR-02`) | Gửi tới `/login`, `/products`, `/coupons`, `/public/orders`, `/public/reservations`, `/public/uploads/..` | Chặn `400` trước khi chạm SQL (`0` ghi DB) | `25/26` chặn đúng `400`/`401`; riêng `PUT /settings` gửi key lạ vẫn trả `200` bỏ qua âm thầm | **PARTIAL** | `ERR-01`, `ERR-02`, Stage 6 |
| **TC-API-05** | API Not Found | Cập nhật & thanh toán trên ID không tồn tại `999999` (`ERR-03`) | Gọi `PUT /products/999999`, `PUT /categories/999999`, `POST /orders/999999/checkout` | Tất cả phải trả `HTTP 404 Not Found` | **`PUT /<crud>/999999` trả `200 Đã cập nhật` giả!** `POST .../checkout` trả `400` thay vì `404`! | **FAIL** | `ERR-03` (`stage11_master_results.json`) |
| **TC-API-06** | API Method | Gửi phương thức `PATCH /products/2` kèm Admin JWT | Kiểm tra hỗ trợ `PATCH` & định dạng lỗi `404` | Hỗ trợ `PATCH` hoặc trả `405`/`404` JSON | Trả `404` định dạng `text/plain` (`"Route not found"`), không hỗ trợ `PATCH` | **FAIL (FORMAT)** | Stage 6 `PATCH_METHOD` |
| **TC-NET-01** | Disconnection | Mở raw TCP socket tới `:8082`, gửi header `Content-Length: 500` nhưng chỉ gửi 16 bytes rồi đóng sập socket (`NET-DISC-01`) | Ngay sau khi ngắt đột ngột, gửi request hợp lệ `GET /public/store` | Máy chủ Shelf và kết nối đơn MySQL `Db._tail` không bị treo, phản hồi bình thường | Phản hồi ngay **`HTTP 200 OK` trong `2.8 ms`** | **PASS** | `NET-DISC-01` |
| **TC-NET-02** | Disconnection | Mở kết nối WebSocket `:8084/api/public/ws` (`101`) rồi đóng sập TCP ngay lập tức (`NET-DISC-02`) | Kiểm tra trạng thái máy chủ và cơ chế tự nối lại của Client | Backend tự gỡ client chết khỏi `_publicClients`; cả `RealtimeSync` (4s) & `api.ts` có timer tự reconnect | Backend khỏe mạnh `200 OK`, cả 2 Frontend đều có logic tự kết nối lại WS sau khi rớt mạng | **PASS** | `NET-DISC-02`, [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart#L117-L122) |
| **TC-NET-03** | Disconnection & Offline | Kiểm tra timeout HTTP client (`api.ts`) và khả năng mở POS `:8083` trong mạng LAN khi đứt cáp Internet WAN (`NET-DISC-03`) | Rà soát `fetch()` trong `api.ts` và tài nguyên khởi động của Flutter Web `:8083` | HTTP request phải có timeout cắt treo; POS nội bộ phải mở được không cần Internet ngoài | **FAIL:** `api.ts` không có `AbortController` timeout; Flutter POS tải `canvaskit.wasm` & Fonts từ `gstatic.com` nên **treo trắng nếu mất Internet WAN**! | **FAIL** | `NET-DISC-03` |
| **TC-NET-04** | Concurrency | Bắn đồng thời **`30` luồng HTTP song song** vào 10 endpoints nặng của cả Customer `:8084` và Admin `:8083` (`CONC-30`) | Đo tỷ lệ thành công và độ trễ xếp hàng qua `Db._tail` | `30/30` trả `200 OK`, không rơi gói hay lỗi tranh chấp `mysql1` | **`30 / 30` đạt `HTTP 200 OK`** (`min=23.2ms`, `p50=41.3ms`, `p95=54.3ms`, `max=54.6ms`, tổng `60.2ms`) | **PASS** | `CONC-30` (`stage11_master_results.json`) |

---

## 5. Nhóm End-to-End & Responsive Đa Thiết bị (`TC-E2E-01` → `TC-RES-06`)

| Mã TC | Loại | Điều kiện Kiểm thử | Các bước Thực hiện | Expected Result | Actual Result | Trạng thái | Bằng chứng |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **TC-E2E-01** | E2E Auth | Đăng nhập Admin → Bấm Đăng xuất (`AuthStore.clear()`) | Thử gửi lại JWT vừa đăng xuất lên `GET /api/dashboard/summary` | Server từ chối `401` | Server vẫn trả **`200 OK`** (JWT không bị thu hồi suốt 7 ngày) | **FAIL** | Stage 8 `flow_01_auth` |
| **TC-E2E-02** | E2E Menu & Cart | Duyệt `/menu` → Lọc/Tìm `"Wagyu"` → Xem chi tiết món `#19` → Thêm 2 phần khác ghi chú độ chín vào giỏ | Kiểm tra hiển thị và cấu trúc dòng trong `CartContext` | Tìm/lọc đúng `3` món; tách 2 dòng giỏ riêng cho *Medium Rare* và *Well Done* | Tìm/lọc `PASS`, nhưng giỏ hàng **gộp chung thành 1 dòng `SL: 2`** nối chuỗi ghi chú và lưu `sessionStorage` (mất khi mở tab mới) | **PARTIAL** | [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx#L93-L122) |
| **TC-E2E-03** | E2E Dine-In | Bàn khách đang ngồi đã ở trạng thái `OCCUPIED` | Mở `CartDrawer` chọn chế độ *Gọi món tại bàn* để gọi thêm món lượt 2 | Cho phép khách tại bàn gọi bổ sung vào hóa đơn đang mở | Bàn `OCCUPIED` bị ẩn khỏi dropdown và bị `POST /public/orders` chặn **`409 Conflict`** | **FAIL** | `BL-GAP-01` |
| **TC-E2E-04** | E2E Booking | Khách kiểm tra giờ trống `/public/reservations/availability` cho đoàn `30` khách | Gọi API với `party_size=30` không chọn khu vực | Từ chối hoặc yêu cầu liên hệ đặt tiệc vì phòng lớn nhất chỉ 12 ghế | Trả **`available: true`** do cộng dồn 48 ghế của cả trong nhà, VIP và ngoài trời | **FAIL** | Stage 8 `avail_30pax_any_slot_open` |
| **TC-E2E-05** | E2E Kitchen | Đơn hàng POS/Web đang ở trạng thái `OPEN` | Tìm chức năng chuyển trạng thái `PREPARING`/`SERVED` hoặc *Hủy món / Hủy đơn* | Có luồng điều phối bếp và hủy đơn nhầm | Không có bất kỳ API hay màn hình UI nào xử lý bếp hoặc hủy đơn `OPEN` | **FAIL** | `BL-GAP-06` |
| **TC-E2E-06** | E2E Reports | `28` đơn hoàn tất trong MySQL (`4.445.476 ₫`) | Đối soát cả 5 API Dashboard & Báo cáo với SQL gốc | Khớp chính xác 100% số đơn và tổng tiền | Khớp tuyệt đối **`28` đơn = `4.445.476,00 ₫`** trên cả 5 API | **PASS** | Stage 8 `flow_12_report_reconciliation` |
| **TC-RES-01** | Responsive `1440px` | Trình duyệt Chromium `1440×900` trên `:8084` và `:8083` | Mở toàn bộ trang Customer & Admin `/products`, `/layout`, `/dashboard` | Hiển thị trọn vẹn mọi cột và nút thao tác | `:8084` `PASS`; nhưng `:8083/#/products` **cắt cụt cột `Tồn kho` và ẩn khuất cột nút `Sửa/Xóa`** ở mép phải! | **FAIL (`:8083`)** | Stage 10 Browser Audit |
| **TC-RES-02** | Responsive `1280px` | Trình duyệt Chromium `1280×800` trên màn hình bán hàng POS `:8083/#/layout` | Kiểm tra bố cục 3 cột (Sidebar + Chọn món + Hóa đơn) | Giữ khung Hóa đơn hiển thị song song cho thu ngân | Khung Hóa đơn bị biến mất, sập thành 3 tab + thanh đáy `"Xem hóa đơn"` do `1280 - 272 = 1008px < 1120px` | **FAIL (`:8083`)** | Stage 10 Browser Audit |
| **TC-RES-03** | Responsive `768px` | Trình duyệt Chromium `768×1024` trên `:8083/#/products` & `/layout` | Kiểm tra bảng sản phẩm và sơ đồ bàn 4 cột | Bảng sản phẩm chuyển sang dạng Thẻ hoặc co cột đọc được; tên bàn rõ số | `DataTable` cắt đôi giữa chữ cột `Nhóm món` (`"Rượu Va..."`); thẻ bàn cắt mất số bàn ở cuối (`"Bàn Thượng Uyển..."`) | **FAIL (`:8083`)** | Stage 10 Browser Audit |
| **TC-RES-04** | Responsive `390px` | Trình duyệt Chromium `390×844` trên `:8084` (`CartDrawer`, `DishDetailModal`, `/menu`) | Đo kích thước vùng chạm các nút tương tác | Đạt tối thiểu `44×44 px` | Nút `-`/`+` trong `CartDrawer` chỉ **`13×13 px`**, trong `DishDetailModal` **`15×15 px`**, ô tìm kiếm cao **`26 px`** | **FAIL (`:8084`)** | Stage 10 Touch Audit |
| **TC-RES-05** | Responsive `360px` | Trình duyệt Chromium `360×800` trên `:8084/reservation` & `CartDrawer` | Cuộn tới nút xác nhận cuối trang `/reservation` và mở `CartDrawer` | Không có phần tử đè chữ hoặc che nút CTA | `MobileBottomDock` + nút `↑` **đè chồng lên nút `"XÁC NHẬN ĐẶT BÀN NGAY"`**; huy hiệu `"GIỎ MÓN"` đè tiêu đề `CartDrawer` | **FAIL (`:8084`)** | Stage 10 `360x800` Audit |
| **TC-RES-06** | Perf / Network | Tải trang `:8083` trên trình duyệt thực tế | Kiểm tra dung lượng & header nén của `main.dart.js` | Bật nén `gzip` (`< 1 MB`) và cache hợp lý | Tải nguyên **`3.39 MB` không nén `gzip`** kèm `Cache-Control: no-store` trên mỗi lần tải lại! | **FAIL (`:8083`)** | Stage 10 Network Audit |

*(Chi tiết 16 kịch bản Kiểm thử Hồi quy `REG-CRIT-01` → `REG-BUG-31` được trình bày chuyên sâu tại báo cáo [REGRESSION_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/REGRESSION_TEST_REPORT.md)).*


---

<!-- Nguồn thành phần 3/4: TEST_EXECUTION_REPORT.md -->

# TEST EXECUTION REPORT — BÁO CÁO KẾT QUẢ THỰC THI KIỂM THỬ TỔNG HỢP (GIAI ĐOẠN 11)

> [!IMPORTANT]
> Báo cáo này ghi nhận trung thực **100% kết quả chạy thực tế** từ các trình biên dịch, công cụ phân tích tĩnh, bộ unit/widget test, trình duyệt đa khung nhìn và các bộ harness kiểm thử tích hợp/API/chịu tải ([stage11_master_test_runner.py](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/scratch/stage11_master_test_runner.py) → [stage11_master_results.json](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/scratch/stage11_master_results.json)). Không có bất kỳ dữ liệu nào trong MySQL bị thay đổi (`db_mutations = {}`) và không có tệp mã nguồn nào bị sửa đổi.

---

## 1. Bảng Tổng hợp Kết quả Thực thi trên 10 Loại Hình Kiểm Thử

| # | Loại hình Kiểm thử | Lệnh / Công cụ Đã Chạy Thực tế | Thời gian | PASS | FAIL / WARN | BLOCKED | NOT RUN | Kết luận Chung |
| :---: | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **1** | **Unit & Widget Test** | `flutter test --no-pub` (`APP-02`) + Kiểm kê `APP-01`, `APP-03` | `6.5s` | **26** | **0** | 0 | **3** *(suite thiếu)* | **PARTIAL** *(Flutter 26/26 PASS; React & Backend `0` unit test)* |
| **2** | **Integration Test** | Cross-Module 3-Tier Suite + `p0_critical_test.dart` / `e2e_luxury_sync_test.dart` | `1.2s` | **2** | **4** | **2** *(Rule 5)* | 0 | **FAIL** *(Lộ 4 lỗi giao tiếp xuyên module)* |
| **3** | **API Test** | `stage6_safe_api_audit.py` (`111` HTTP requests + `3` WS checks) | `1.8s` | **106** | **8** | **18** *(Write commit)* | 0 | **PARTIAL** *(`GET /settings` `500`, `PUT 999999` trả `200` giả)* |
| **4** | **End-to-End (E2E) Test** | `stage8_e2e_runner.py` (`18` luồng nghiệp vụ nhà hàng) | `2.1s` | **8** | **9** | 0 | **1** *(UI Ca thu ngân)* | **PARTIAL** *(Đứt gọi món lượt 2, kẹt `SEATED`, thiếu luồng Bếp)* |
| **5** | **Regression Test** | Kiểm chứng `16` mã vá lỗi lịch sử (`CRIT-*`, `HIGH-*`, `BUG-*`) | `0.9s` | **13** | **3** | 0 | 0 | **PARTIAL** *(`BUG-12`, `BUG-09`, `BUG-31` tái phát/chưa triệt để)* |
| **6** | **Responsive Test** | Chromium Live Browser (`1440`, `1280`, `768`, `390`, `360`) | Thực tế | **34** | **11** | 0 | 0 | **FAIL** *(Cắt bảng CRUD, mất cột Bill POS `1280px`, nút `13×13px`)* |
| **7** | **Build Test** | `vite build` (`APP-01`), `flutter build web --release` (`APP-02`), `dart compile kernel` (`APP-03`) | `1.29s` / `23.6s` / `2.4s` | **3** | **0** | 0 | 0 | **PASS (`100%` biên dịch sạch cả 3 ứng dụng)** |
| **8** | **Static Analysis** | `tsc --noEmit` (`APP-01`), `flutter analyze` (`APP-02`), `dart analyze` (`APP-03`) | `0.8s` / `1.3s` / `1.1s` | **2** | **1** *(`39` infos)* | 0 | 0 | **WARN** *(`flutter analyze` exit `1` với `39` info)* |
| **9** | **Lint** | `flutter_lints ^6.0.0` (`APP-02`); kiểm tra ESLint (`APP-01`) & Dart `lints` (`APP-03`) | `1.3s` | **0** | **1** *(`39` infos)* | 0 | **2** *(Chưa cấu hình)* | **INCOMPLETE** *(Thiếu ESLint & Backend `analysis_options.yaml`)* |
| **10** | **Type Check** | TypeScript `5.9.3` (`strict: true`) & Dart `3.14.0` Sound Null Safety | `0.8s` | **3** | **0** *(tĩnh)* | 0 | 0 | **PASS (Tĩnh)** *(Lưu ý mất an toàn kiểu động `Map` lúc runtime)* |

---

## 2. Nhật ký Bằng chứng Thực thi Trình biên dịch & Phân tích Tĩnh (Build / Static / Lint / Type)

### 2.1. `APP-01` — Customer Website (`React 19 + TypeScript + Vite 6.4.6`)
- **Type Check (`npm run typecheck` → `tsc --noEmit`):** Exit code **`0`** (`0` lỗi kiểu với cờ nghiêm ngặt `strict: true`, `noUnusedLocals: true`, `noUnusedParameters: true`).
- **Production Build (`npx vite build`):** Exit code **`0`** trong **`1.29 giây`** (`1,626` modules transformed):
  - Đã xác nhận Vite tự tách thành công **4 gói lazy-route** (`AboutPage` `4.19 kB` gzip, `ContactPage` `4.49 kB` gzip, `MenuPage` `4.64 kB` gzip, `ReservationPage` `7.20 kB` gzip) bên cạnh `vendor` (`18.35 kB` gzip) và `index` (`95.56 kB` gzip).
- **Thiếu hụt hạ tầng QA:** Không có ESLint (`NOT CONFIGURED`) và không có Vitest/Jest unit tests (`0` test files).

### 2.2. `APP-02` — Admin & POS Dashboard (`Flutter Web 3.50.1`)
- **Unit & Widget Tests (`flutter test --no-pub`):** Exit code **`0`** — **`26 / 26` kịch bản `PASS`** trong `6.5 giây` ([widget_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/widget_test.dart) & [responsive_audit_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/responsive_audit_test.dart)).
  - **Phát hiện điểm mù quan trọng của Unit/Widget Test giả lập (`Mock Blindspot`):** Trong `responsive_audit_test.dart`, `MockClient` giả lập `/settings` luôn trả `200 OK` (nên không phát hiện được lỗi `HTTP 500 Blob` ngoài đời thực), đồng thời widget `SingleChildScrollView` ngăn không cho Flutter ném ngoại lệ `RenderFlex overflow` nên test báo `PASS` dù ngoài trình duyệt thực tế ở `1440px` và `768px` bảng `/products` cắt khuất toàn bộ cột nút `Sửa/Xóa`! Ngoài ra phân hệ mới `ReservationsPage` chưa có bài test nào trong `frontend/test/`.
- **Static Analysis & Lint (`flutter analyze --no-pub`):** Exit code **`1`** (`39 issues found` trong `1.3 giây`, gồm `0` errors, `0` warnings, `39` infos):
  - `38` thông báo `deprecated_member_use`: `'package:flutter/material.dart' is deprecated after v3.47.0-0.0.pre. Use package:material_ui/material_ui.dart instead` (trên SDK Flutter `3.50.1`).
  - `1` thông báo `prefer_interpolation_to_compose_strings` tại [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L779).
- **Release Web Build (`flutter build web --release --no-pub`):** Exit code **`0`** trong **`23.6 giây`**, vượt qua kiểm tra tương thích WebAssembly (`Wasm dry run succeeded`) và rút gọn `98.5%` dung lượng font icon.

### 2.3. `APP-03` — Shared Backend (`Dart 3.14.0 + Shelf`)
- **Static Analysis (`dart analyze`):** Exit code **`0`** (`No issues found!` trên toàn bộ `8,160` dòng của `server.dart`, `luxury_module.dart` và 2 tệp test).
- **Kernel Build (`dart compile kernel bin/server.dart`):** Exit code **`0`**, biên dịch sạch toàn bộ cây mã nguồn ra tệp nhị phân `.dill`.
- **Thiếu hụt hạ tầng QA:** Chưa cấu hình `analysis_options.yaml` (`package:lints`); hai tệp test hiện có ([p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart), [e2e_luxury_sync_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/e2e_luxury_sync_test.dart)) ghi/xóa trực tiếp trên DB cấu hình trong `.env` mà chưa có chế độ khởi tạo schema kiểm thử tạm (`restaurant_pos_test`), dẫn tới trạng thái **`BLOCKED`** khi kiểm thử trên môi trường có dữ liệu cần bảo toàn.

---

## 3. Phân tích Kết quả 5 Hạng mục Kiểm thử Tương tác Đặc biệt

1. **Lỗi Phát sinh khi Các Module Tương tác (`Cross-Module Interaction Failures`):**
   - **`Reservations` ↔ `Orders` ↔ `Payments` (`FAIL`):** Khi module Đặt bàn bàn giao khách sang module POS (`POST /reservations/<id>/seat`), nó bỏ rơi `client_token` (làm hỏng module *Tra cứu đơn của khách* với lỗi `403`) và bỏ qua module *Khóa tồn kho*; sau đó khi module *Thanh toán* chốt đơn `COMPLETED`, nó không gọi ngược lại để đóng phiếu bên module *Đặt bàn* (`RSV-531075` kẹt ở `SEATED`).
   - **`Soft-Delete Trash` ↔ `Catalog CRUD` (`FAIL`):** Module Xóa mềm giữ dòng cũ trong bảng gốc với `deleted_at IS NOT NULL`, va chạm trực tiếp với ràng buộc `UNIQUE` của MySQL ở 4 module (`products`, `tables`, `customers`, `coupons`), đồng thời hàm quét liên kết `inspectEntityRelations` chưa tích hợp với bảng `reservations`.
   - **`RBAC Permissions` ↔ `POS Checkout/Orders` (`FAIL`):** Module Phân quyền động cập nhật bảng `role_permissions`, nhưng module Bán hàng/Thu ngân lại kiểm tra cứng chuỗi tên vai trò nên phớt lờ quyết định thu hồi quyền của Admin.
2. **Dữ liệu Giữa Frontend – Backend – Database (`3-Tier Data Fidelity`):**
   - **Đứt gãy nghiêm trọng nhất (`FAIL`):** Cột `TEXT` tiếng Việt trong MySQL `store_settings` đi qua `mysql1` biến thành đối tượng `Blob`, làm nổ `jsonEncode` `HTTP 500` tại `GET /settings` và biến thành các ô nhập rỗng nguy hiểm trên giao diện Flutter.
   - **Sai lệch siêu dữ liệu kênh bán (`FAIL`):** `23/23` đơn khách đặt từ giao diện React (`KH-*`) bị ghi xuống MySQL với `order_source = 'POS'` và `cashier_id = 1`.
   - **Cân đối số học tiền tệ (`PASS`):** `100%` (`28/28`) đơn hoàn tất khớp chính xác tuyệt đối `4.445.476,00 ₫` xuyên suốt MySQL `orders` ↔ MySQL `payments` ↔ 5 API Báo cáo Admin.
3. **Xử lý Các Tình huống Lỗi (`Fault & Error Handling`):**
   - Bắt tốt JSON bị cắt cụt giữa chừng (`ERR-01 -> 400`), JSON sai cấu trúc gốc (`ERR-02 -> 400`), ID âm/chữ (`400`), path traversal (`400`).
   - **Thất bại ở mã phản hồi & rò rỉ lỗi (`FAIL`):** `PUT /<crud>/999999` báo `200 Đã cập nhật` giả khi không có dòng nào được sửa (`ERR-03`); `POST .../checkout` báo `400` thay vì `404` khi đơn không tồn tại; nhiều khối `catch (e)` trả nguyên chuỗi lỗi nội bộ `$e` về cho trình duyệt.
4. **Hệ thống khi Mất Kết nối (`Disconnection & Offline Resilience`):**
   - **Phía Backend & WebSocket (`PASS`):** Khi thử nghiệm ngắt sập socket TCP giữa lúc đang truyền dở body `POST /login` (`NET-DISC-01`) và ngắt sập WebSocket ngay sau khi nâng cấp `101` (`NET-DISC-02`), tiến trình Dart Shelf và hàng đợi đơn kết nối MySQL `Db._tail` không hề bị kẹt, phản hồi request kế tiếp trong `2.8 ms`; class `Db` có cơ chế tự ping sau `45s` nhàn rỗi và tự mở lại kết nối MySQL khi đứt pipe (`_isConnectionFailure`). Cả 2 Frontend đều có vòng lặp tự động kết nối lại WebSocket (`4s` trên POS).
   - **Phía Frontend HTTP & Vận hành LAN Offline (`FAIL`):** `fetch()` trong `customer-web/src/services/api.ts` không cài `AbortController` timeout (treo spinner vô hạn nếu gói tin bị drop lửng); nghiêm trọng hơn, `Admin & POS (:8083)` tải `canvaskit.wasm` và phông chữ từ `gstatic.com` nên **không thể mở màn hình bán hàng trong mạng LAN nội bộ nếu quán bị rớt Internet nhà mạng**.
5. **Xử lý Đồng thời (`Concurrency`):**
   - Thử nghiệm bắn đồng thời **`30` luồng song song** xuyên qua 2 Nginx Proxy (`CONC-30`): đạt **`30 / 30` (`100%` `HTTP 200 OK`)**, độ trễ `min = 23.2 ms`, trung vị `p50 = 41.3 ms`, `p95 = 54.3 ms`, hoàn tất toàn bộ 30 luồng trong **`60.2 ms`**.
   - Tuy nhiên do mọi truy vấn xếp hàng tuần tự qua 1 kết nối MySQL duy nhất (`Db._tail`), độ trễ tăng tuyến tính theo số luồng (`từ ~2ms đơn lẻ lên ~54ms ở luồng thứ 30`), và ở các thao tác ghi đồng thời (`POST /reservations/<id>/seat`, `POST /public/reservations`) vẫn còn cửa sổ race condition do đọc kiểm tra trạng thái bên ngoài transaction.


---

<!-- Nguồn thành phần 4/4: REGRESSION_TEST_REPORT.md -->

# REGRESSION TEST REPORT — BÁO CÁO KIỂM THỬ HỒI QUY (GIAI ĐOẠN 11)

> [!IMPORTANT]
> Báo cáo kiểm thử hồi quy này gồm 2 phần cốt lõi:
> 1. **Kiểm chứng Hồi quy Lịch sử (`Historical Fix Verification`):** Quét toàn bộ mã nguồn dự án, thu thập đủ **16 mã sửa lỗi lịch sử** (`CRIT-01` → `CRIT-03`, `HIGH-05`, `BUG-01` → `BUG-31`) từng được ghi chú trong code và kiểm thử trực tiếp xem các bản vá đó còn hoạt động bền vững hay đã bị thủng/tái phát khi mở rộng thêm phân hệ mới (*Luxury Module*).
> 2. **Danh mục Mốc Hồi quy Bắt buộc cho Đợt Sửa lỗi Sắp tới (`Forward Regression Baseline`):** Bộ chỉ tiêu kiểm thử hồi quy chống làm hỏng các tính năng đang chạy tốt khi tiến hành vá các lỗi của Giai đoạn 1–11.

---

## 1. Kết quả Kiểm thử Trực tiếp 16 Bản Vá Lịch sử trong Kho Mã (`13 PASS` / `3 FAIL`)

| Mã Lịch sử | Nội dung Bản vá Gốc trong Mã nguồn | Vị trí Ghi nhận | Kết quả Kiểm thử Hiện tại | Bằng chứng & Phân tích Tái phát |
| :---: | :--- | :--- | :---: | :--- |
| **`CRIT-01`** | Khóa tự đăng ký công khai `POST /register` ngay sau khi hệ thống đã có tài khoản nhân sự đầu tiên. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2335) | **PASS** | Gọi `POST /register` trả `403 Forbidden` trong `6.0ms`; route `/register` trên Flutter cũng tự chuyển hướng về `/login`. |
| **`CRIT-02`** | `GET /products` và `/public/menu` phải JOIN bảng `categories` → `tax_rates` (kể cả danh mục cha) để trả đúng `tax_percent`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3261), `p0_critical_test.dart#L154` | **PASS** | Kiểm chứng thực tế `GET /products` và `GET /public/products/19` trả chính xác `tax_percent = "8.00"`. |
| **`CRIT-03`** | Đơn nội bộ POS phải sinh mã `POS-*`, gắn đúng `cashier_id`, tính chuẩn VAT và khi chốt ca chỉ cộng doanh thu Tiền mặt vào két. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2263), `#L2525` | **PASS** | Đối soát các đơn `POS-*` trong MySQL khớp 100% `subtotal + tax - discount = total_amount` và gắn đúng `cashier_id`. |
| **`HIGH-05`** | Chỉ `ADMIN` (đối chiếu trực tiếp `user_roles` từ DB mỗi request) mới được gọi `/employees`, `/backups`, `PUT /settings`, `PUT /permissions`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1336), `#L4357`, `#L4586`, `#L4755` | **PASS** | Đã thử nghiệm token `MANAGER (#2)` (kể cả giả mạo claim `"role":"ADMIN"` trong JWT) đều bị chặn `403 Forbidden`. |
| **`BUG-01`** | Sau khi `POST /backups/restore` nạp bản sao lưu cũ, tự động chạy lại `initDatabase` + `initLuxuryDatabase` để không thiếu cột xóa mềm/bảng mới. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4850-L4854) | **PASS** | Mã nguồn dòng `4851–4854` đã gọi đủ cả 4 hàm `initDatabase`, `seed`, `initLuxuryDatabase`, `seedLuxuryGastronomy`. |
| **`BUG-05`** | Khởi tạo bộ quyền vận hành đầy đủ cho vai trò `MANAGER` để đồng bộ với giao diện `RolesPage`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1177), `luxury_module.dart#L190` | **PASS** | Truy vấn bảng `role_permissions` xác nhận `MANAGER` đã được cấp đủ `43/44` quyền vận hành (bao gồm cả 8 quyền mới của Luxury Module). |
| **`BUG-06` & `BUG-14`** | Tính tồn kho khả dụng (`stock_quantity`) phải trừ đi số lượng món đang nằm trong các đơn `OPEN` chưa thanh toán. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2718), `#L5159` | **PASS** | Cả `/products`, `/public/menu`, `/public/showcase`, `/public/products/<id>` và `_assertAndLockAvailableStockInTx` đều trừ tồn kho giữ chỗ chuẩn *(chỉ thiếu ở bước nhận đặt bàn `/reservations/<id>/seat`)*. |
| **`BUG-07`** | Cô lập khay nháp món, mã giảm giá và ghi chú riêng theo từng bàn (`_draftsByTable`) trên màn hình bán hàng POS. | [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L108-L136) | **PASS** | Chuyển đổi qua lại giữa các bàn trên `/layout` giữ độc lập giỏ nháp, coupon và ghi chú của từng bàn. |
| **`BUG-09`** | *"Thanh toán nguyên tử toàn bàn (hỗ trợ gộp nhiều đơn + coupon toàn bàn)"* tại `POST /tables/<id>/checkout`. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3029-L3075) | **FAIL (CHƯA NGUYÊN TỬ)** | Mặc dù tiêu đề comment ghi *"THANH TOÁN NGUYÊN TỬ TOÀN BÀN"*, vòng lặp dòng `3062–3071` gọi `_checkoutOrderAtomic` mở **transaction riêng rẽ cho từng đơn**! Nếu đơn thứ 2 lỗi, đơn thứ 1 đã `COMMIT` không thể rollback! |
| **`BUG-10`** | Cập nhật thông tin, đổi vai trò, đặt lại mật khẩu và Khóa/Mở khóa tài khoản nhân viên, chặn tự khóa Admin cuối cùng. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4438-L4565) | **PASS** | Chặn tự khóa bản thân và khóa tài khoản có hiệu lực tức thì trên middleware `auth(db)`. |
| **`BUG-11`** | Kênh WebSocket nội bộ `/ws` bắt buộc phải xác thực JWT nhân viên hợp lệ trước khi nâng cấp kết nối. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2207-L2226) | **PASS** | Kiểm chứng trực tiếp cả qua HTTP lẫn raw WebSocket Upgrade không có token đều bị chặn `401 Unauthorized`. |
| **`BUG-12`** | *"Thu hồi quyền xóa/thêm/sửa bàn trái phép của `CASHIER`"* (`DELETE rp ... WHERE role_name='CASHIER' AND permission_code='tables.write'`). | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1171-L1175) vs [#L3478](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3478) | **FAIL (HỒI QUY BYPASS)** | Trong DB, `CASHIER` đúng là có `0` quyền `tables.write` (chặn được `POST/DELETE /tables`), **NHƯNG `PUT /tables/<id>/status` (`#L3478`) vẫn hardcode cho phép `CASHIER`** bất chấp Admin tắt quyền trong `/permissions`! |
| **`BUG-19`** | Tách bạch tác động chiết khấu Giờ vàng toàn cục khi tính thuế VAT trên từng dòng món ăn. | `server.dart#L1730`, `p0_critical_test.dart#L234` | **PASS** | Giá sau Giờ vàng được làm tròn trước rồi mới nhân `%` thuế VAT của danh mục tương ứng trên cả `/public/orders` và `/orders`. |
| **`BUG-24`** | Tự động kích hoạt callback `Api.onUnauthorized` xóa `AuthStore` và điều hướng về `/login` khi Backend trả `401`. | [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart#L16), [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L20) | **PASS** | Đã nối `Api.onUnauthorized = () => router.go('/login');` ngay trong `main()`. |
| **`BUG-28`** | Gom truy vấn chống `N+1` trên `GET /permissions`, stream `mysqldump` ra đĩa chống tràn RAM và dùng range bounds `created_at >= ?` cho báo cáo. | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4672), `#L4788`, `#L4871` | **PASS** | `GET /permissions` chỉ dùng 2 câu SQL phẳng phản hồi trong **`3.0 ms`**; các câu lọc khoảng ngày đã dùng `created_at >= ? AND created_at < DATE_ADD(?, INTERVAL 1 DAY)`. |
| **`BUG-31`** | *"Database dumps & local backups (BUG-31)"* — chặn đưa các tệp sao lưu `.sql` lên kho mã Git. | [.gitignore](file:///Users/aigen/Downloads/bai_thu-main/.gitignore#L50-L53) | **FAIL (TÁI PHÁT GIT)** | `.gitignore` đã thêm `*.sql` và `myapp/backups/*.sql`, **nhưng quên chạy `git rm --cached`**, dẫn tới cả **4 tệp `.sql` chứa dữ liệu nhạy cảm** vẫn còn nằm nguyên trong `git ls-files`! |

---

## 2. Bộ Mốc Kiểm Thử Hồi Quy Cho Giai Đoạn Khắc Phục Tiếp Theo (`Forward Regression Suite`)

Khi đội ngũ phát triển tiến hành sửa các lỗi đã phát hiện trong 11 giai đoạn kiểm toán này, cần chạy lại **10 chốt chặn hồi quy** dưới đây để đảm bảo việc sửa lỗi không phá vỡ các luồng đang chạy ổn định:

1. **Khi sửa lỗi `GET /settings` (`Instance of 'Blob'`, `BE-BUG-01`):** Phải kiểm tra hồi quy đồng thời cả `PUT /settings`, `GET /public/store` và `GET /public/showcase` để đảm bảo ký tự tiếng Việt UTF-8 hiển thị nguyên vẹn trên cả 2 Frontend và không lộ các khóa hệ thống bắt đầu bằng dấu gạch dưới `_`.
2. **Khi nâng cấp `Db` từ kết nối đơn `_tail` sang Connection Pool (`BE-BUG-02`):** Phải chạy lại bài test khóa dòng đồng thời (`SELECT ... FOR UPDATE`) trên tồn kho món ăn và lượt dùng `coupons` để đảm bảo không xuất hiện race condition hay deadlock giữa các kết nối trong pool.
3. **Khi chuyển kiểm tra quyền `/orders`, `/checkout`, `/tables/<id>/status` sang bảng `role_permissions` (`SEC-04` / `REG-BUG-12`):** Phải đảm bảo vai trò `CASHIER` mặc định vẫn bán hàng và thanh toán được tại POS (nhờ quyền `orders.checkout`), và chỉ bị chặn khi Admin chủ động tắt quyền đó trên trang Phân quyền.
4. **Khi mở khóa cho khách gọi thêm món lượt 2 trên bàn `OCCUPIED` (`BL-GAP-01`):** Phải yêu cầu xác thực `X-Client-Token` của phiên bàn đang mở (hoặc mã PIN/QR bàn hợp lệ) để ngăn khách ngồi bàn khác hoặc người ngoài quán gọi món phá hoại vào bàn đang ăn.
5. **Khi tự động chuyển `reservations.status -> 'COMPLETED'` lúc thanh toán đơn POS (`BL-GAP-02`):** Nếu một bàn có nhiều đơn gọi thêm (`multiple OPEN orders`), chỉ chuyển phiếu đặt bàn sang `COMPLETED` khi **toàn bộ** các đơn mở của bàn đó đã được tất toán xong.
6. **Khi khắc phục xung đột `UNIQUE` với Soft-Delete `deleted_at` (`DB-BUG-03`):** Kiểm tra hồi quy chức năng *Khôi phục từ Thùng rác (`POST /void-reasons/<id>/restore`)* để xử lý êm đẹp(`409 Conflict` thông báo rõ ràng) nếu trong lúc bản ghi cũ nằm trong thùng rác, Admin đã tạo một bản ghi mới trùng tên/mã đó.
7. **Khi thu hẹp Nginx Proxy trên cổng Customer `:8084` chỉ cho phép `/api/public/*` (`SEC-02`):** Phải kiểm tra hồi quy toàn bộ ảnh món ăn `/public/uploads/<name>` và kênh WebSocket `/api/public/ws` trên Customer Website vẫn tải bình thường `100%`.
8. **Khi bật nén `gzip` và điều chỉnh `Cache-Control` cho Flutter POS `:8083` (`PERF-01`):** Đảm bảo `index.html` và `flutter_bootstrap.js` vẫn giữ `no-cache` để trình duyệt thu ngân luôn nhận bản cập nhật mới ngay khi deploy mà không bị kẹt bản JS cũ.
9. **Khi thu gọn Sidebar và nâng ngưỡng chuyển `DataTable -> Card` lên `1024px` (`UI-P1-01`, `UI-P1-02`):** Chạy lại toàn bộ `26` bài test trong `flutter test` kết hợp kiểm tra trên trình duyệt thật ở cả 5 mốc `1440px`, `1280px`, `768px`, `390px`, `360px`.
10. **Khi tách môi trường Database kiểm thử (`restaurant_pos_test`):** Cấu hình `p0_critical_test.dart` và `e2e_luxury_sync_test.dart` bắt buộc chạy trên schema riêng biệt (`DB_NAME=restaurant_pos_test`) để có thể tích hợp tự động vào CI/CD mà không bao giờ chạm tới dữ liệu vận hành thật.


---
