# 12_FINAL_AUDIT — BÁO CÁO KIỂM TOÁN PHẦN MỀM CUỐI CÙNG, DANH MỤC 45 LỖI & MỨC ĐỘ SẴN SÀNG PHÁT HÀNH (GIAI ĐOẠN 12)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả tổng kết Giai đoạn 12 (Bảng 17 chỉ số định lượng chuẩn hóa, Checklist cuối cùng 53 chức năng, Danh mục hợp nhất 45 lỗi `BUG-01..BUG-45`, Phụ lục đối chiếu giải quyết 5 mâu thuẫn bằng bằng chứng thực tế và Báo cáo đánh giá Go/No-Go kèm 12 cổng điều kiện bắt buộc).

---

<!-- Nguồn thành phần 1/4: FINAL_SOFTWARE_AUDIT.md -->

# FINAL SOFTWARE AUDIT — BÁO CÁO KIỂM TOÁN PHẦN MỀM TỔNG HỢP CUỐI CÙNG (GIAI ĐOẠN 12)

> [!IMPORTANT]
> Báo cáo này tổng hợp toàn bộ kết quả kiểm toán thực chứng từ **Giai đoạn 1 đến Giai đoạn 11** trên hệ thống Quản lý Nhà hàng & Đặt bàn Fine-Dining **"L'Âme & Lửa"** ([myapp/](file:///Users/aigen/Downloads/bai_thu-main/myapp)). Mọi con số và nhận định dưới đây đều dựa trên bằng chứng mã nguồn, phản hồi HTTP/WebSocket trực tiếp, truy vấn MySQL `8.4.13`, đo đạc trình duyệt đa khung nhìn và kết quả trình biên dịch/kiểm thử tự động — **không lặp lại bất kỳ giả định thiếu bằng chứng nào, không chỉnh sửa mã nguồn (`0` file thay đổi) và không làm biến đổi cơ sở dữ liệu (`0` bản ghi thay đổi)**.

---

## 1. Bức Tranh Kiến Trúc Hệ Thống Đã Kiểm Chứng

```mermaid
flowchart LR
    subgraph Client["Tầng Giao Diện Người Dùng"]
        CW["APP-01: Customer Website\nReact 19 + TS + Vite + Nginx\n(0.0.0.0:8084)"]
        AD["APP-02: Admin & POS Dashboard\nFlutter Web 3.50.1 + Nginx\n(0.0.0.0:8083)"]
    end

    subgraph Server["Tầng Ứng Dụng & Đồng Bộ"]
        BE["APP-03: Shared Backend API\nDart 3.14 + Shelf REST & Dual WS\n(127.0.0.1:8082 -> :8080)"]
    end

    subgraph Data["Tầng Lưu Trữ"]
        DB[("DB-01: MySQL 8.4.13\nSchema: restaurant_pos\n40 Bảng | 281 Cột | 40 FK")]
    end

    CW -- "REST /api/public/*\nWS /api/public/ws" --> BE
    CW -. "LỖ HỔNG SEC-02:\nProxy lộ /api/* Admin" .-> BE
    AD -- "REST /api/* (Bearer JWT)\nWS /api/ws?token=<jwt>" --> BE
    BE -- "1 Kết nối đơn mysql1\nHàng đợi tuần tự Db._tail" --> DB
```

- **APP-01 — Customer Website ([customer-web/](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web)):** React `19.3.1` + TypeScript `5.9.3` + Vite `6.4.6`, phục vụ trải nghiệm thực khách Fine Dining (Trang chủ 7 chương, Thực đơn & Dish Atelier, Khay tuyển chọn 2 chế độ, Đặt bàn & Tra cứu thẻ điện tử `RSV-XXXXXX`, Câu chuyện thương hiệu, Liên hệ & Đặt tiệc VIP).
- **APP-02 — Admin & POS Dashboard ([frontend/](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend)):** Flutter Web `3.50.1` (`go_router` Hash URL `/#/...`), phục vụ Thu ngân, Lễ tân, Quản lý và Quản trị viên (POS 3 cột thời gian thực, Điều phối đặt bàn sang POS, 19 danh mục/báo cáo `CrudPage`, Dashboard KPI, Nhân sự & RBAC 44 quyền, Thùng rác xóa mềm, Sao lưu SQL).
- **APP-03 — Shared Backend ([backend/](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend)):** Dart `3.14.0` + `shelf` / `shelf_router` / `shelf_web_socket` viết trong 2 tệp chính [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) (`5,905` dòng) và [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart) (`2,255` dòng).
- **DB-01 — Shared Database ([docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml)):** MySQL `8.4.13` InnoDB (`utf8mb4`), `40` bảng, `281` cột, `40` khóa ngoại (`FOREIGN KEY`), `96` chỉ mục (`INDEX`), `0` Trigger / Stored Procedure.

---

## 2. Bảng Tổng Hợp 17 Chỉ Số Định Lượng Bắt Buộc (Đã Đối Soát Xuyên Giai Đoạn 1–11)

| STT | Chỉ số Kiểm toán Yêu cầu | Con số Xác thực | Giải trình Chi tiết & Nguồn Bằng chứng |
| :---: | :--- | :---: | :--- |
| **1** | **Tổng số trang** | **`33` trang định tuyến hoạt động**<br>*(Tổng `40` đơn vị giao diện)* | • **`5` trang** trên Customer Web (`:8084`: `/`, `/menu`, `/reservation`, `/about`, `/contact`).<br>• **`28` trang** trên Admin & POS (`:8083`: `/login` + `27` trang trong `AppShell`).<br>• Nếu tính toàn bộ đơn vị trong [PAGE_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/PAGE_INVENTORY.md): `40` mục = `33` trang có route + `3` ngăn kéo/overlay toàn cục (`DishDetailModal`, `CartDrawer`, `CurtainMenu`) + `2` route chỉ redirect (`/`, `/register`) + `2` trang Flutter cũ đã ngắt route (`LandingPage`, `CustomerHomePage`). |
| **2** | **Tổng số module** | **`17` module thành phần**<br>*(`8` phân hệ nghiệp vụ)* | • **`8` module Customer Web** (`CW-01..CW-08`) + **`7` module Admin/POS** (`AD-01..AD-07`) + **`2` module Backend** (`server.dart`, `luxury_module.dart`) theo [MODULE_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/MODULE_INVENTORY.md).<br>• Gom theo miền nghiệp vụ đầu–cuối trong [FEATURE_MATRIX.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FEATURE_MATRIX.md): **`8` phân hệ** (`MOD-BRAND`, `MOD-MENU-CART`, `MOD-RESERVATION`, `MOD-POS-ORDER`, `MOD-CATALOG-FLOOR`, `MOD-CRM-CMS`, `MOD-REPORT`, `MOD-SEC-SYS`). |
| **3** | **Tổng số chức năng** | **`53` chức năng**<br>*(`48` trong phạm vi + `5` mở rộng POS)* | Kiểm kê xuyên suốt `F-01` → `F-53` tại [FINAL_FEATURE_CHECKLIST.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FINAL_FEATURE_CHECKLIST.md), gồm **`48` chức năng thuộc phạm vi hệ thống hiện tại** và **`5` chức năng mở rộng POS tương lai** đã dựng sẵn khung bảng/danh mục trong CSDL (`F-27..F-31`). |
| **4** | **Số chức năng hoàn thành** | **`31 / 53` (`58.5%`)**<br>*(`31 / 48` = `64.6%` phạm vi hiện tại)* | Đạt trọn vẹn cả **6 lớp thực thi** (Giao diện → Sự kiện → Xử lý logic → Gọi API → Đọc/Ghi MySQL thật → Xử lý kết quả & Đồng bộ WebSocket) mà không bị lỗi chặn luồng chính. |
| **5** | **Số chức năng chưa hoàn thành** | **`22 / 53` (`41.5%`)**<br>*(`17` trong phạm vi + `5` mở rộng)* | Phân rã chính xác (`31 + 22 = 53`):<br>• **`12` chức năng hoàn thành một phần / lỗi nhánh (`PARTIAL` / `BROKEN`):** `F-09, F-15, F-20, F-21, F-24, F-35, F-38, F-41, F-43, F-45, F-49, F-50`.<br>• **`1` chức năng chỉ mới có Backend API, chưa có UI:** `F-26` (Quản lý ca `work_sessions`).<br>• **`2` chức năng mới có giao diện tĩnh (`UI ONLY`):** `F-05, F-07`.<br>• **`2` chức năng chưa xác minh trực tiếp (`NOT VERIFIED`):** `F-34` (Native Windows/Android), `F-53` (`POST /backups/restore` không chạy đè DB sống).<br>• **`5` chức năng mở rộng POS mới có khung DB (`SCHEMA ONLY`):** `F-27..F-31`. |
| **6** | **Số chức năng mới có giao diện** | **`2` chức năng nghiệp vụ**<br>*(+ `2` trang mồ côi đã ngắt route)* | 1. **`F-05`:** Triết lý 3 trụ cột, Câu chuyện 3 hồi, Lịch sử `2018–2026` & Hồ sơ Đội ngũ Đầu bếp (dữ liệu tĩnh trong [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L22-L49) & [AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx#L8-L60)).<br>2. **`F-07`:** Bản đồ Vector SVG Quận 1 vẽ cứng tọa độ trong [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L139-L299).<br>*(Lưu ý thêm: `LandingPage` và `CustomerHomePage` của Flutter là `5,005` dòng UI cũ không còn đường dẫn truy cập).* |
| **7** | **Số chức năng chưa kết nối API** | **`11` chức năng**<br>*(`6` trong phạm vi + `5` mở rộng; `15` API thừa)* | • **6 chức năng trong phạm vi chưa nối (hoặc nối thiếu chiều) API:** `F-05` (Story/Chef tĩnh), `F-07` (Bản đồ SVG tĩnh), `F-15` (Gắn gia vị vào món `product_spices`), `F-26` (Ca làm việc `/sessions/*` chưa có UI gọi), `F-35` (Đa ảnh `product_images` chưa có API/UI ghi & chưa render `gallery`), `F-45` (`activity_logs` & `inventory_transactions` chưa có API đọc/UI).<br>• **5 chức năng mở rộng POS chưa có API:** `F-27..F-31`.<br>• **Ở chiều ngược lại:** Có **`15 / 120` API Backend** đã cài đặt nhưng Frontend không gọi ([FRONTEND_BACKEND_CONNECTION.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FRONTEND_BACKEND_CONNECTION.md)). |
| **8** | **Số chức năng chưa lưu Database** | **`10` chức năng không lưu được DB**<br>*(+ `4` chức năng lưu thiếu/sai trường)* | • **10 chức năng không lưu dữ liệu mục tiêu xuống MySQL:** `F-50` (`/store-settings` lỗi `500` chặn tải + thiếu 2 cột UI + `PUT` bỏ qua key mới), `F-41` (`/contacts` kẹt validate `status` trên UI không thể lưu phản hồi & Backend bỏ trống `replied_by`), `F-35` (`product_images` `0` `INSERT`), `F-15` (`product_spices` `0` `INSERT`), `F-38` (`/areas` không lưu được `ambiance_tag`/`image_url` từ UI), `F-26` (`work_sessions` `0` ca lưu từ UI), `F-05` & `F-07` (`UI-only`), `F-27` & `F-28` (`order_item_voids`, `refunds` `0` dòng).<br>• **4 chức năng lưu thiếu/sai dữ liệu:** `F-19` (`PUT /reservations/<id>` bỏ qua sửa tên/SĐT/dị ứng), `F-20` (nhận bàn bỏ trống `orders.client_token = NULL`), `F-21` (`23/23` đơn khách Web bị lưu `order_source='POS'`), `F-24` (thanh toán xong quên cập nhật `reservations.status='COMPLETED'`). |
| **9** | **Số liên kết hoạt động** | **`82 / 91` hạng mục ánh xạ (`90.1%`)**<br>*(`118 / 129` điểm nhấn link cá thể)* | Theo [LINK_MAPPING.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/LINK_MAPPING.md):<br>• `25 / 29` nhóm liên kết nội bộ Customer Web hoạt động chuẩn.<br>• `7 / 12` nhóm liên kết điều hướng Admin/POS hoạt động chuẩn (bao phủ toàn bộ `27/27` mục Sidebar menu và phân trang `CrudPage`).<br>• **`50 / 50` liên kết & giao thức bên ngoài (`100%`)** trả `HTTP 200 OK` hoặc chuẩn RFC (`45` ảnh Unsplash, `1` Google Maps, `1` Google Fonts CSS, `1` ảnh `gstatic`, `tel:`, `mailto:`). |
| **10** | **Số liên kết bị lỗi** | **`9 / 91` hạng mục ánh xạ (`9.9%`)**<br>*(`11 / 129` điểm nhấn + `1` rule Nginx)* | Theo [BROKEN_LINK_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BROKEN_LINK_REPORT.md):<br>• **`1` Dead Link vòng lặp hoàn toàn:** `AD-L01` (nút `"← Trang chủ"` trên `/#/login` tự vòng lại `/#/login`).<br>• **`4` liên kết dẫn lệch trạng thái đích / thiếu tham số:** `CW-L03` (pill `KH-xxxx` không mở `CartDrawer`, `RSV-xxxxxx` không mở tab `LOOKUP`), `CW-L22` (`?subject=Dat+Tiec+VIP` không dấu), `CW-L26` (`?with_preorder=1` không chuyển tab khi đang ở `/reservation`), `AD-L09` (`Mở đơn POS` thiếu `?table_id=`).<br>• **`1` thẻ giả tương tác (No-op Card):** `CW-L19` (ảnh Không gian hiện con trỏ `"ĐẶT KHU NÀY"` nhưng không gắn link).<br>• **`3` nhóm nút điều hướng Admin không ẩn theo RBAC động:** `AD-L05` (3 nút `/reservations`), `AD-L08` (2 tab đáy Mobile), `AD-L10` (nút `"Bố trí nút bán"` với `CASHIER`). *(Cộng `1` lỗi đường dẫn ảnh tĩnh `:8083/public/uploads/*` thiếu Nginx proxy).* |
| **11** | **Tổng số API** | **`120` API Endpoints** | Gồm **`118` HTTP REST Endpoints** + **`2` WebSocket Endpoints** (`WS /ws`, `WS /public/ws`), chia thành `64` endpoint sinh từ `16` bộ `crud()` và `56` endpoint chuyên biệt trong `server.dart` (`42`) & `luxury_module.dart` (`14`) ([API_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/API_INVENTORY.md)). |
| **12** | **Số API hoạt động** | **`119 / 120` API (`99.2%`)**<br>*(`1` API sập `HTTP 500`)* | • **`104` API** đang nối trực tiếp với Frontend và vận hành ổn định.<br>• **`15` API** hoạt động đúng trên Backend nhưng Frontend chưa gọi.<br>• **Chỉ `1` API sập `HTTP 500`:** `GET /settings` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584) — lỗi `Blob`).<br>*(Lưu ý ngữ nghĩa mã HTTP: `16` API `PUT /<crud>/<id>` trả `200` thay vì `404` khi ID không tồn tại).* |
| **13** | **Số luồng nghiệp vụ thành công** | **`6 / 18` đạt `PASS` trọn vẹn**<br>*(`6 / 12` luồng cốt lõi `PASS` 100%; `11 / 12` thông suốt Happy Path lượt 1)* | Theo [BUSINESS_FLOW_TESTS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BUSINESS_FLOW_TESTS.md) & [E2E_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/E2E_TEST_REPORT.md):<br>• **`6` luồng `PASS` toàn diện:** `E2E-02` (Thực đơn/Tìm/Lọc/Chi tiết), `E2E-05` (Đặt bàn → Duyệt → Tra cứu WS), `E2E-06` (Hủy đặt bàn & nhả bàn), `E2E-07` (Tạo món + ảnh → Đồng bộ Web), `E2E-11` (Quản lý bàn 2 chiều), `E2E-12` (Đối soát 5 báo cáo khớp `4.445.476,00 ₫`).<br>• **`10` luồng `PARTIAL`** (thông suốt chiều thuận nhưng hở chiều hủy/lượt 2/đồng bộ hậu thanh toán).<br>• **`1` luồng `FAIL`:** `E2E-14` (`GET /settings -> 500`).<br>• **`1` luồng `UI NOT CONNECTED`:** `E2E-17` (`work_sessions`). |
| **14** | **Tổng số lỗi theo mức độ** | **`45` lỗi hợp nhất**<br>*(Đã khử trùng lặp toàn dự án)* | Phân loại chuẩn tại [FINAL_BUG_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FINAL_BUG_REPORT.md):<br>• 🔴 **`CRITICAL`:** **`3` lỗi** (`BUG-01` .. `BUG-03`)<br>• 🟠 **`HIGH`:** **`13` lỗi** (`BUG-04` .. `BUG-16`)<br>• 🟡 **`MEDIUM`:** **`19` lỗi** (`BUG-17` .. `BUG-35`)<br>• 🔵 **`LOW`:** **`10` lỗi** (`BUG-36` .. `BUG-45`) |
| **15** | **Các vấn đề bảo mật** | **`16` phát hiện bảo mật (`SEC-01..16`)**<br>*(Gom thành `9` mã lỗi hợp nhất)* | `1 Critical` (`SEC-01`: 4 file `.sql` trong Git + `.env` `0644`), `5 High` (`SEC-02`: cổng `:8084` lộ `/api/*` Admin; `SEC-03`: JWT 7 ngày không thu hồi + lộ trên URL `/ws?token=`; `SEC-04`: bypass `role_permissions` ở `/orders`, `/checkout`, `/sessions`; `SEC-05`: thiếu CSP/XFO + `CORS: *`; `SEC-06`: giả mạo `X-Real-IP`), `6 Medium` (`SEC-07..12`), `4 Low` (`SEC-13..16`) — chi tiết tại [SECURITY_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/SECURITY_AUDIT.md). |
| **16** | **Các vấn đề hiệu năng** | **`13` điểm nghẽn hiệu năng**<br>*(Gom thành `6` mã lỗi hợp nhất)* | Gồm `1 Critical` (`main.dart.js` `3.39 MB` không `gzip`, ép `no-store` và phụ thuộc CDN `gstatic.com` làm POS treo khi mất WAN), `1 High` (toàn Backend dùng 1 kết nối MySQL đơn `Db._tail`), và `11 Medium` (`BrandPreloader` khóa cứng `1.55s`, tải 14 file font `.woff2`, `~36 KB` `<style>` inline, `0%` ảnh có `srcset`/`sizes`, thiếu nén ảnh upload `5 MB`, `CustomCursor` chạy `rAF` 60fps vĩnh viễn, `SmoothScrollAndOrb` chặn `wheel` `passive: false`, thiếu 21 index DB & `SELECT * LIMIT 500`) — chi tiết tại [PERFORMANCE_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/PERFORMANCE_REPORT.md). |
| **17** | **Các vấn đề UX/UI** | **`18` vấn đề UX/UI & Responsive**<br>*(Gom thành `10` mã lỗi hợp nhất)* | Gồm `1 Critical` (bẫy trắng form vẫn cho bấm Lưu trên `/store-settings`), `3 High` (khóa form sửa `/contacts`; bảng `/products` cắt mất cột `Tồn kho` & `Sửa/Xóa` ở `1440px` và POS `/layout` sập cột Hóa đơn ở `1280px`; nút `-`/`+` `CartDrawer` chỉ `13×13 px`, auto-zoom iOS & `MobileBottomDock` che CTA ở `360px`), cùng các vấn đề mở cưỡng bức `CartDrawer`, cắt mất số bàn POS (`"Bàn Thượng U..."`), độ tương phản nút `#059669` chỉ `3.77:1` (`< 4.5:1`), tắt ngữ nghĩa trợ năng Flutter, lệch thương hiệu `"Restaurant POS"` và 18 selector chữ `< 12px` — chi tiết tại [UX_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/UX_AUDIT.md) & [RESPONSIVE_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/RESPONSIVE_TEST_REPORT.md). |

---

## 3. Đánh Giá Tổng Hợp Chất Lượng Kỹ Thuật Theo Từng Tầng

### 3.1. Điểm Mạnh Nền Tảng Đã Được Kiểm Chứng Thực Tế
1. **Biên dịch, Kiểu tĩnh & Build Production sạch 100% (`PASS`):**
   - `tsc --noEmit` + `vite build` (`1.29s`) trên `APP-01`: **`0` lỗi kiểu TypeScript**.
   - `flutter analyze` (`0` error, `0` warning — chỉ `39` `info` deprecation), `flutter test --no-pub` (`26/26 PASS`), `flutter build web --release` (`23.6s`, Wasm dry-run `PASS`) trên `APP-02`.
   - `dart analyze` (`0` issues) & `dart compile kernel` (`PASS`) trên `APP-03`.
2. **Độ chính xác Số học Tài chính & Khóa Kho Cạnh tranh (`PASS`):**
   - Đối soát chéo **5 API báo cáo doanh thu** với truy vấn SQL gốc trên `28` đơn `COMPLETED` khớp tuyệt đối từng đồng (**`4.445.476,00 ₫`**, sai số `0,00 ₫`).
   - Đặt đơn và thanh toán khóa dòng `SELECT ... FOR UPDATE` trên `products` và `coupons`, chống âm kho và chống dùng lố lượt mã giảm giá khi chịu tải đồng thời `30` luồng song song (`30/30 HTTP 200`, P95 `16.4 ms`).
3. **Đồng bộ Thời gian thực Hai Chiều (`Dual WebSocket Bus` — `PASS`):**
   - Tách riêng kênh `/api/public/ws` (đã lọc dữ liệu nhạy cảm cho khách) và `/api/ws` (yêu cầu Staff JWT cho POS/Admin), tự động kết nối lại sau `3.5s–4s` khi đứt mạng.
4. **Phòng vệ SQL Injection & Băm Mật khẩu Cơ bản Tốt:**
   - `100%` giá trị người dùng nhập đi qua tham số hóa `?`; mật khẩu băm `BCrypt` (cost `10`), kiểm tra `users.is_active` từ DB trên mỗi request và kiểm tra Magic Bytes khi tải ảnh.

### 3.2. Ba Nhóm Rủi Ro Lớn Nhất Cản Trở Vận Hành Thực Tế
1. **Rủi ro Mất an toàn Dữ liệu & Phơi nhiễm Hạ tầng (`BUG-01`, `BUG-02`, `BUG-04`, `BUG-05`, `BUG-06`):**
   - Lỗi `GET /settings -> 500` đặt quản trị viên trước nguy cơ vô tình bấm Lưu xóa trắng cấu hình quán; 4 tệp `.sql` chứa dữ liệu nhạy cảm nằm trong Git; cổng công khai `:8084` mở đường vào `/api/*` của Admin; và JWT 7 ngày không thể thu hồi sau khi nhân viên đăng xuất.
2. **Rủi ro Đứt gãy Nghiệp vụ Nhà hàng Tại Bàn (`BUG-09`, `BUG-10`, `BUG-11`, `BUG-18`):**
   - Khách đang dùng bữa tại bàn (`OCCUPIED`) bị chặn không cho gọi thêm món/đồ uống lượt 2 trên điện thoại; khách đặt bàn sau khi nhận bàn không xem được hóa đơn của mình (`403`) và khi thu ngân thanh toán xong thì phiếu đặt bàn vẫn treo mãi ở `SEATED`; thu ngân gõ nhầm món vào đơn `OPEN` không có bất kỳ nút Hủy món hay Hủy đơn nào để giải phóng bàn.
3. **Rủi ro Hiệu năng Khởi động POS & Tương thích Thiết bị Thực tế (`BUG-03`, `BUG-15`, `BUG-16`):**
   - Tệp `main.dart.js` `3.39 MB` tải thô không nén mỗi lần F5 và treo trắng nếu nhà hàng mất Internet ra Google CDN; màn hình Laptop thu ngân `1280×800` bị mất cột Hóa đơn trực tiếp; bảng `/products` cắt khuất nút `Sửa/Xóa` ngay cả ở `1440px`; và nút tăng giảm món trên điện thoại khách chỉ rộng `13×13 px`.

---

## 4. Danh Mục Hồ Sơ Bằng Chứng Kiểm Toán Từ Giai Đoạn 1 – 11

| Giai đoạn | Chủ đề Kiểm toán | Hồ sơ Báo cáo Chi tiết Đã Lập |
| :---: | :--- | :--- |
| **GĐ 1** | Khám phá Dự án & Kiến trúc | [PROJECT_OVERVIEW.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/PROJECT_OVERVIEW.md), [PROJECT_STRUCTURE.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/PROJECT_STRUCTURE.md), [TECHNOLOGY_STACK.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/TECHNOLOGY_STACK.md), [MODULE_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/MODULE_INVENTORY.md) |
| **GĐ 2** | Nghiệp vụ & Phân quyền | [BUSINESS_REQUIREMENTS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BUSINESS_REQUIREMENTS.md), [FEATURE_MATRIX.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FEATURE_MATRIX.md), [USER_ROLES_AND_PERMISSIONS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/USER_ROLES_AND_PERMISSIONS.md), [BUSINESS_FLOW_OVERVIEW.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BUSINESS_FLOW_OVERVIEW.md) |
| **GĐ 3** | Trang giao diện & Component | [PAGE_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/PAGE_INVENTORY.md), [UI_AUDIT_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/UI_AUDIT_REPORT.md), [COMPONENT_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/COMPONENT_INVENTORY.md) |
| **GĐ 4** | Route, Điều hướng & Liên kết | [ROUTE_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/ROUTE_INVENTORY.md), [LINK_MAPPING.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/LINK_MAPPING.md), [NAVIGATION_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/NAVIGATION_AUDIT.md), [BROKEN_LINK_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BROKEN_LINK_REPORT.md) |
| **GĐ 5** | Chức năng Hai Frontend | [FRONTEND_FUNCTIONAL_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FRONTEND_FUNCTIONAL_AUDIT.md), [FRONTEND_API_MAPPING.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FRONTEND_API_MAPPING.md), [UI_INTERACTION_TESTS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/UI_INTERACTION_TESTS.md) |
| **GĐ 6** | Backend & 120 API Endpoints | [API_INVENTORY.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/API_INVENTORY.md), [API_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/API_TEST_REPORT.md), [BACKEND_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BACKEND_AUDIT.md), [FRONTEND_BACKEND_CONNECTION.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FRONTEND_BACKEND_CONNECTION.md) |
| **GĐ 7** | Cơ sở dữ liệu MySQL 8.4 | [DATABASE_SCHEMA_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/DATABASE_SCHEMA_AUDIT.md), [DATABASE_RELATIONSHIPS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/DATABASE_RELATIONSHIPS.md), [DATABASE_QUERY_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/DATABASE_QUERY_AUDIT.md), [DATA_INTEGRITY_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/DATA_INTEGRITY_REPORT.md) |
| **GĐ 8** | 18 Luồng Nghiệp vụ E2E | [BUSINESS_FLOW_TESTS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BUSINESS_FLOW_TESTS.md), [E2E_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/E2E_TEST_REPORT.md), [BUSINESS_LOGIC_GAPS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/BUSINESS_LOGIC_GAPS.md) |
| **GĐ 9** | Kiểm toán Bảo mật Toàn diện | [SECURITY_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/SECURITY_AUDIT.md), [AUTHENTICATION_TESTS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/AUTHENTICATION_TESTS.md), [AUTHORIZATION_TESTS.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/AUTHORIZATION_TESTS.md) |
| **GĐ 10** | UX/UI, Responsive & Hiệu năng | [UX_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/UX_AUDIT.md), [RESPONSIVE_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/RESPONSIVE_TEST_REPORT.md), [PERFORMANCE_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/PERFORMANCE_REPORT.md), [UI_IMPROVEMENT_PLAN.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/UI_IMPROVEMENT_PLAN.md) |
| **GĐ 11** | Kiểm thử Phần mềm Tổng hợp | [TEST_PLAN.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/TEST_PLAN.md), [TEST_CASES.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/TEST_CASES.md), [TEST_EXECUTION_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/TEST_EXECUTION_REPORT.md), [REGRESSION_TEST_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/REGRESSION_TEST_REPORT.md) |
| **GĐ 12** | Tổng kết & Lộ trình Triển khai | [FINAL_SOFTWARE_AUDIT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FINAL_SOFTWARE_AUDIT.md), [FINAL_FEATURE_CHECKLIST.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FINAL_FEATURE_CHECKLIST.md), [FINAL_BUG_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/FINAL_BUG_REPORT.md), [IMPROVEMENT_ROADMAP.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/IMPROVEMENT_ROADMAP.md), [RELEASE_READINESS_REPORT.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/RELEASE_READINESS_REPORT.md) |


---

<!-- Nguồn thành phần 2/4: FINAL_FEATURE_CHECKLIST.md -->

# FINAL FEATURE CHECKLIST — DANH SÁCH KIỂM TRA TRẠNG THÁI CHỨC NĂNG CUỐI CÙNG (GIAI ĐOẠN 12)

> [!NOTE]
> Danh sách này cập nhật lại toàn bộ **53 chức năng (`F-01` → `F-53`)** từ Giai đoạn 2 bằng **bằng chứng kiểm thử sống từ Giai đoạn 3–11** (kiểm tra trình duyệt thực tế, `111` kịch bản API, kiểm toán `40` bảng MySQL và `18` luồng E2E). Một chức năng chỉ được gắn nhãn **`COMPLETED`** khi hoàn tất trọn vẹn từ Giao diện → Sự kiện → Logic → API → Lưu/Đọc MySQL thật → Phản hồi kết quả mà không có lỗi chặn luồng chính.

---

## 1. Bảng Thống Kê Đối Soát Trạng Thái Chức Năng (Khớp Chỉ Số #3 → #8)

| Phân loại Trạng thái Cuối cùng | Số lượng | Tỷ lệ (`/53`) | Tỷ lệ Phạm vi Hiện tại (`/48`) | Mã Chức năng Cụ thể |
| :--- | :---: | :---: | :---: | :--- |
| ✅ **`COMPLETED` (Hoàn thành E2E)** | **`31`** | `58.5%` | `64.6%` | `F-01..04`, `F-06`, `F-08`, `F-10..14`, `F-16..19`, `F-22`, `F-23`, `F-25`, `F-32`, `F-33`, `F-36`, `F-37`, `F-39`, `F-40`, `F-42`, `F-44`, `F-46..48`, `F-51`, `F-52` |
| 🟠 **`PARTIAL / BROKEN` (Hoàn thành một phần / Lỗi nhánh)** | **`12`** | `22.6%` | `25.0%` | `F-09`, `F-15`, `F-20`, `F-21`, `F-24`, `F-35`, `F-38`, `F-41`, `F-43`, `F-45`, `F-49`, `F-50` |
| 🟣 **`BACKEND ONLY` (Có API & DB, chưa nối UI)** | **`1`** | `1.9%` | `2.1%` | `F-26` (`work_sessions` — `/sessions/*`) |
| 🟡 **`UI ONLY` (Mới có giao diện tĩnh)** | **`2`** | `3.8%` | `4.2%` | `F-05` (Câu chuyện & Đầu bếp), `F-07` (Bản đồ SVG Quận 1) |
| ⚪ **`NOT VERIFIED` (Chưa chạy trực tiếp môi trường đích)** | **`2`** | `3.8%` | `4.2%` | `F-34` (Native Windows/Android), `F-53` (`POST /backups/restore` bảo toàn DB Audit) |
| 🔵 **`SCHEMA ONLY / OUT OF SCOPE` (Mở rộng POS tương lai)** | **`5`** | `9.4%` | — | `F-27` (KDS Bếp), `F-28` (Hủy món/Hoàn tiền), `F-29` (In ESC/POS), `F-30` (Thanh toán Online), `F-31` (Giao hàng) |
| **TỔNG CỘNG (`Hoàn thành: 31` + `Chưa hoàn thành: 22`)** | **`53`** | **`100.0%`** | **`100.0%` (`48`)** | **100% chức năng đã đối chiếu mã nguồn & dữ liệu thực** |

### Đối Chiếu Riêng Chỉ Số #6, #7, #8:
- **Chỉ số #6 — Mới có giao diện (`UI-only`):** **`2` chức năng** (`F-05`, `F-07`) *(cộng `2` trang Flutter cũ mồ côi `LandingPage`, `CustomerHomePage` không còn route)*.
- **Chỉ số #7 — Chưa kết nối (hoặc nối thiếu chiều) API:** **`11` chức năng** (`6` trong phạm vi: `F-05`, `F-07`, `F-15`, `F-26`, `F-35`, `F-45` + `5` mở rộng POS: `F-27..F-31`; cùng `15` endpoint Backend chưa được UI gọi).
- **Chỉ số #8 — Chưa lưu được dữ liệu mục tiêu xuống Database:** **`10` chức năng** (`F-05`, `F-07`, `F-15`, `F-26`, `F-27`, `F-28`, `F-35`, `F-38`, `F-41`, `F-50`), cộng **`4` chức năng có lưu nhưng lưu thiếu/sai cột trạng thái** (`F-19`, `F-20`, `F-21`, `F-24`).

---

## 2. Checklist Chi Tiết Từng Phân Hệ (UI ↔ API ↔ MySQL)

### 2.1. Phân Hệ 1 — Thương Hiệu, Giao Diện & Hiệu Ứng Customer Website (`CW-01, CW-02, CW-06..08`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-01` | Hero Trang chủ, trạng thái mở cửa, số bàn trống realtime & Chef Spotlight | ✅ | ✅ `GET /public/showcase`, `WS /public/ws` | ✅ Đọc `store_settings`, `dining_tables`, `products` | ✅ **`COMPLETED`** | [HeroSection.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/home/HeroSection.tsx) — `9/9` bàn trống đồng bộ tức thì (`< 5ms`). |
| `F-02` | Lookbook Món ăn nổi bật (`is_featured`) tương tác & thêm nhanh vào Khay | ✅ | ✅ `GET /public/showcase`, `/public/menu` | ✅ Đọc `products.is_featured` | ✅ **`COMPLETED`** | [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L139-L294) — Hiển thị chuẩn 6 món Signature. |
| `F-03` | Khu vực Không gian nhà hàng đồng bộ từ CSDL kèm link đặt bàn khu vực | ✅ | ✅ `GET /public/showcase` | ✅ Đọc `table_areas` | ✅ **`COMPLETED`** | Link chân thẻ `/reservation?area=<id>` chạy đúng *(riêng ảnh thẻ chưa gắn `onClick` — `BUG-22`)*. |
| `F-04` | Đánh giá khách hàng (`customer_reviews`) & Sự kiện/Mã ưu đãi (`culinary_events`) | ✅ | ✅ `GET /public/showcase` | ✅ Đọc `customer_reviews`, `culinary_events`, `coupons` | ✅ **`COMPLETED`** | Chuyển tab đánh giá & sao chép mã `NOCTURNE15` / `LAME200` mở `CartDrawer` mượt. |
| `F-05` | Triết lý thương hiệu, Câu chuyện 3 hồi, Lịch sử `2018–2026` & Hồ sơ Đầu bếp | ✅ | ❌ Không có API | ❌ Không lưu DB | 🟡 **`UI ONLY`** | Nội dung biên tập cứng trong [AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx#L8-L60) & `HomePage.tsx`. |
| `F-06` | Trang Liên hệ: Thông tin quán động & Form gửi liên hệ/tiệc VIP | ✅ | ✅ `POST /public/contacts` | ✅ Ghi `contact_messages` | ✅ **`COMPLETED`** | [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx) — Validate chặt, ghi DB & phát WS sang Admin. |
| `F-07` | Bản đồ Vector Quận 1 trên Trang liên hệ *(kèm link Google Maps ngoài)* | ✅ | ❌ Không nối API tọa độ | ❌ Tọa độ SVG cứng | 🟡 **`UI ONLY`** | SVG vẽ cố định tại [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L139-L299); link mở Google Maps đạt `HTTP 200`. |
| `F-08` | Hệ thống 13 hiệu ứng chuyển động & hỗ trợ `prefers-reduced-motion` | ✅ | — *(Client Engine)* | — *(Client State)* | ✅ **`COMPLETED`** | Đủ 13 hiệu ứng; lưu ý tối ưu vòng lặp `rAF` & `wheel` (`BUG-30`, `BUG-32`). |
| `F-09` | Thiết kế Đáp ứng đa khung nhìn (`1440px` → `360px`) & Thanh điều hướng Mobile | ⚠️ Lỗi cắt bảng/nút nhỏ | — | — | 🟠 **`PARTIAL`** | Đo thực tế GĐ 10: cắt bảng `/products` ở `1440px`, sập cột Hóa đơn POS ở `1280px`, nút `-`/`+` `13×13px` & che nút đặt bàn ở `360px` (`BUG-15`, `BUG-16`). |
| `F-10` | Cấu hình SEO (`OpenGraph`, JSON-LD `Restaurant`, `SeoTitleSync`) | ✅ | — | — | ✅ **`COMPLETED`** | [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L7-L39), [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L14-L42). |

---

### 2.2. Phân Hệ 2 — Thực Đơn, Khuyến Mãi & Khay Chọn Món (`CW-03, CW-04`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-11` | Thực đơn phân nhóm cha–con, tìm kiếm, lọc khoảng giá & lọc Signature | ✅ | ✅ `GET /public/menu` | ✅ Đọc `categories`, `products` | ✅ **`COMPLETED`** | [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx) — Tìm/lọc tức thì `14` món, `8` nhóm *(lưu ý báo lỗi mạng `BUG-24`)*. |
| `F-12` | Ngăn kéo Chi tiết món (`DishDetailModal`): khẩu vị, tồn kho khả dụng, món kết hợp | ✅ | ✅ `GET /public/products/<id>` | ✅ Đọc `products`, `item_notes` | ✅ **`COMPLETED`** | [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx) — Nạp đúng thuế, ghi chú và 3 món ăn kèm. |
| `F-13` | Tự động tính giảm giá Giờ vàng (`Happy Hour`) theo khung giờ & thứ | ✅ | ✅ `/public/menu`, `POST /orders` | ✅ Đọc `happy_hours`, `happy_hour_products` | ✅ **`COMPLETED`** | `_evaluateHappyHours()` tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1720-L1850). |
| `F-14` | Chọn & kiểm tra điều kiện Mã giảm giá (`Coupon`) kèm tính thuế VAT | ✅ | ✅ `/public/showcase`, `/orders`, `/checkout` | ✅ Ghi `coupon_usages` (`FOR UPDATE`) | ✅ **`COMPLETED`** | Khóa dòng chống vượt `usage_limit` chính xác *(lưu ý cạnh bấm `Lưu đơn` POS ở `BUG-21`)*. |
| `F-15` | Gắn Gia vị / Topping phụ thu (`product_spices`) vào món ăn & cộng tiền đơn | ⚠️ Chỉ có CRUD danh mục `/spices` | ❌ Chưa nối API gắn món/đơn | ❌ Bảng `product_spices` `0` dòng lưu | 🟠 **`PARTIAL`** | Mới quản lý danh mục `spices` rời, chưa nối vào món ăn hay giỏ hàng (`BUG-25`). |

---

### 2.3. Phân Hệ 3 — Đặt Bàn Trực Tuyến & Điều Phối Lễ Tân (`CW-05, AD-02`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-16` | Kiểm tra khung giờ trống (`11:00–21:00`) theo ngày, số khách & khu vực | ✅ | ✅ `GET /public/reservations/availability` | ✅ Đọc `dining_tables`, `reservations` | ✅ **`COMPLETED`** | Hoạt động chuẩn cho đoàn `1..12` khách trên UI *(cần sửa lỗi cộng dồn 48 ghế xuyên khu vực ở Backend — `BUG-20`)*. |
| `F-17` | Đặt bàn trực tuyến 3 bước (kèm món đặt trước) & sinh thẻ `RSV-XXXXXX` | ✅ | ✅ `POST /public/reservations` | ✅ Ghi `reservations`, `reservation_items`, `customers` | ✅ **`COMPLETED`** | [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L156-L207). |
| `F-18` | Tra cứu trạng thái đặt bàn realtime & khách tự hủy bảo mật (`client_token`/SĐT) | ✅ | ✅ `GET/POST /public/reservations/<code>` | ✅ Đọc/Cập nhật `reservations` + nhả bàn | ✅ **`COMPLETED`** | Chặn khách lạ `403` chuẩn xác; cần bổ sung rate-limit chống dò mã (`BUG-08`). |
| `F-19` | Lễ tân/Admin lọc, tạo lịch đặt hộ khách & duyệt xếp bàn thực tế | ✅ | ✅ `GET/POST/PUT /reservations` | ⚠️ `PUT` bỏ qua sửa tên/SĐT/ghi chú dị ứng | ✅ **`COMPLETED`** | [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart) — Quy trình duyệt & giữ bàn `RESERVED` chuẩn *(lưu ý `PUT` thiếu cột sửa ở `BUG-19`)*. |
| `F-20` | Nhận khách đặt bàn vào bàn thực tế (`OCCUPIED`) & mở đơn POS tự động | ✅ | ✅ `POST /reservations/<id>/seat` | ⚠️ Lưu thiếu `orders.client_token = NULL` | 🟠 **`PARTIAL`** | Tạo đơn `POS-RSV-*` thành công, nhưng khách xem hóa đơn bị chặn `403`, thiếu khóa `FOR UPDATE` tồn kho & chuyển sang `/layout` chưa chọn đúng bàn (`BUG-10`, `BUG-12`, `BUG-22`). |

---

### 2.4. Phân Hệ 4 — Gọi Món Tại Bàn & Bán Hàng POS (`CW-04, AD-03`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-21` | Khách gọi món trực tiếp tại bàn (`DINE_IN`), khóa kho & theo dõi đơn `KH-xxxx` | ✅ | ✅ `POST /public/orders`, `GET /public/orders/<id>` | ⚠️ Lưu sai `order_source='POS'` (`23/23` đơn) | 🟠 **`PARTIAL`** | Gọi lượt 1 thành công, **nhưng chặn hoàn toàn gọi thêm món lượt 2 khi bàn đã `OCCUPIED`/`RESERVED` (`409`)** và ghi sai nguồn đơn (`BUG-09`, `BUG-18`). |
| `F-22` | Sơ đồ bàn thời gian thực trên POS, tách giỏ nháp theo bàn & chuông báo WS | ✅ | ✅ `GET /tables`, `/orders`, `WS /ws` | ✅ Đọc `dining_tables`, `orders` | ✅ **`COMPLETED`** | [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart). |
| `F-23` | Tạo đơn POS mới & gộp món gọi thêm (`allowMerge`) vào đơn `OPEN` của bàn | ✅ | ✅ `POST /orders` | ✅ Ghi `orders`, `order_items` (`FOR UPDATE`) | ✅ **`COMPLETED`** | Chống sinh đơn rác trên cùng bàn rất tốt. |
| `F-24` | Thanh toán POS từng đơn hoặc gộp cả bàn, trừ kho vật lý & giải phóng bàn | ✅ | ✅ `POST /tables/<id>/checkout` | ⚠️ Quên chuyển `reservations` từ `SEATED` → `COMPLETED` | 🟠 **`PARTIAL`** | Tiền & kho chính xác 100%, nhưng làm treo vĩnh viễn phiếu đặt bàn `RSV-531075` ở `SEATED` và vòng lặp gộp bàn chưa bọc chung 1 transaction (`BUG-10`, `BUG-17`). |
| `F-25` | Tùy chỉnh bố trí nút bán nhanh & màu sắc món trên màn hình POS (6 trang) | ✅ | ✅ `CRUD /layout`, `PUT /layout/reorder` | ✅ Ghi `sale_screen_layout` | ✅ **`COMPLETED`** | Lưu vị trí và màu nút bán nhanh ổn định. |
| `F-26` | Mở ca / Đóng ca thu ngân & đối soát tiền mặt đầu ca – cuối ca (`work_sessions`) | ❌ Không có UI | ❌ UI chưa gọi `/sessions/*` | ❌ `0` ca lưu từ UI POS | 🟣 **`BACKEND ONLY`** | Backend đã viết xong `3` API `/sessions/*` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2227-L2330)), thiếu quyền RBAC & chưa có màn hình POS (`BUG-06`, `BUG-26`). |
| `F-27` | Màn hình Bếp (KDS) cập nhật trạng thái chế biến (`NEW → PREPARING → SERVED`) | ❌ | ❌ | ❌ Không lưu chuyển trạng thái | 🔵 **`SCHEMA ONLY`** | Mới có cột `ENUM` trong DB, thuộc lộ trình mở rộng POS. |
| `F-28` | Hủy món lẻ / Hủy đơn `OPEN` (`order_item_voids`) & Hoàn tiền (`refunds`) | ❌ | ❌ | ❌ `2` bảng `0` bản ghi | 🔵 **`SCHEMA ONLY`** | Việc thiếu hủy đơn `OPEN` hiện gây kẹt bàn `OCCUPIED` khi nhập nhầm (`BUG-11`). |
| `F-29` | Kết nối in hóa đơn ra máy in nhiệt vật lý (ESC/POS LAN/Bluetooth) | ❌ | ❌ | — *(Chỉ lưu danh mục IP)* | 🔵 **`OUT OF SCOPE`** | Mở rộng phần cứng giai đoạn sau. |
| `F-30` | Thanh toán trực tuyến tự động qua cổng VNPay / MoMo / VietQR Webhook | ❌ | ❌ | — | 🔵 **`OUT OF SCOPE`** | Nhà hàng thu tiền tại quầy POS. |
| `F-31` | Đặt món giao hàng tận nơi & theo dõi vận chuyển (Delivery) | ❌ | ❌ | — | 🔵 **`OUT OF SCOPE`** | Hệ thống tập trung mô hình Fine Dining tại nhà hàng. |

---

### 2.5. Phân Hệ 5 — Quản Trị Danh Mục Hàng Hóa, Khu Vực & Bàn (`AD-04`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-32` | Quản trị Mặt hàng (`/products`): thêm/sửa/xóa mềm, giá, tồn kho, Signature | ✅ | ✅ `CRUD /products` | ✅ Ghi `products`, `deleted_records` | ✅ **`COMPLETED`** | Cần khắc phục lỗi tràn ngang cắt nút `Sửa/Xóa` ở `1440px` (`BUG-15`) và xung đột `UNIQUE` khi xóa mềm (`BUG-13`). |
| `F-33` | Tải ảnh món ăn từ máy lên Server (kiểm tra Magic Bytes PNG/JPEG/GIF/WebP) | ✅ | ✅ `POST /uploads/image` | ✅ Lưu file đĩa + URL vào DB | ✅ **`COMPLETED`** | Chặn tệp giả mạo SVG/script tốt (`SEC-16`). |
| `F-34` | Chọn ảnh gốc trên ứng dụng Native Windows (`.exe`) & chạy bản Android | ⚠️ Stub Windows | — | — | ⚪ **`NOT VERIFIED`** | `windows/runner` chưa đăng ký `MethodChannel` ([local_image_picker_stub.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/local_image_picker_stub.dart#L23)); không có thư mục `myapp/frontend/android/` (`BUG-42`). |
| `F-35` | Quản trị & hiển thị thư viện nhiều ảnh phụ cho 1 món ăn (`product_images`) | ❌ Chỉ có 1 ô `image_url` | ❌ Chưa nối chiều ghi & chưa render `gallery` | ❌ Bảng `product_images` `0` dòng | 🟠 **`PARTIAL`** | `GET /public/products/<id>` có `SELECT` `product_images`, nhưng không có nơi lưu và `DishDetailModal` bỏ qua `gallery` (`BUG-25`). |
| `F-36` | Quản trị 7 danh mục nền tảng (`/categories`, `/tax-rates`, `/item-notes`, `/happy-hours`, `/coupons`, `/payment-methods`, `/devices`) | ✅ | ✅ `7` bộ `CRUD` | ✅ Ghi `7` bảng MySQL | ✅ **`COMPLETED`** | Cây danh mục 2 cấp, bộ chọn giờ vàng và chip gợi ý ghi chú hoạt động mượt. |
| `F-37` | Quản lý Bàn ăn (`/tables`) & đổi nhanh trạng thái bàn (`PUT /tables/<id>/status`) | ✅ | ✅ `CRUD /tables`, `PUT .../status` | ✅ Ghi `dining_tables` | ✅ **`COMPLETED`** | Cần sửa kiểm tra cứng role `CASHIER` trên `PUT .../status` (`BUG-06`). |
| `F-38` | Quản lý Khu vực bàn (`/areas`) gồm nhãn không gian (`ambiance_tag`) & ảnh khu vực | ⚠️ Thiếu 2 ô nhập trên UI | ✅ `CRUD /areas` đã hỗ trợ 4 cột | ❌ Không lưu được `ambiance_tag`, `image_url` từ UI | 🟠 **`PARTIAL`** | [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L55-L59) mới khai báo `area_name` và `description` (`BUG-25`). |

---

### 2.6. Phân Hệ 6 — Khách Hàng, Liên Hệ & CMS Sự Kiện/Đánh Giá (`AD-05`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-39` | Quản lý Khách hàng (`/customers`) & tự động lưu khách theo SĐT | ✅ | ✅ `CRUD /customers` | ✅ Ghi `customers` | ✅ **`COMPLETED`** | Cần thu hẹp quyền đọc danh bạ hàng loạt của `CASHIER` (`BUG-29`). |
| `F-40` | Quản trị CMS Ưu đãi & Sự kiện (`/events`) và Đánh giá (`/reviews`) đồng bộ WS | ✅ | ✅ `CRUD /events`, `CRUD /reviews` | ✅ Ghi `culinary_events`, `customer_reviews` | ✅ **`COMPLETED`** | Nên đổi ô `is_approved` sang Switch và thêm ô `cta_link` cho `/events` (`BUG-25`). |
| `F-41` | Quản lý & cập nhật trạng thái xử lý Hộp thư Liên hệ (`/contacts`) trên Admin | 🔴 Hỏng form Sửa | ❌ Bị chặn trước khi gọi `PUT /contacts/<id>` | ❌ Không lưu được trạng thái & `replied_by` | 🟠 **`PARTIAL` (`BROKEN` Sửa)** | Xung đột `_enumValues['status']` của Bàn ăn trong [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L119) chặn cứng nút Lưu (`BUG-14`). |

---

### 2.7. Phân Hệ 7 — Dashboard Tổng Quan & Báo Cáo Đối Soát (`AD-06`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-42` | Dashboard Tổng quan: 4 KPI, Biểu đồ doanh thu ngày `fl_chart`, Top món bán chạy | ✅ | ✅ `GET /dashboard/summary` | ✅ Tổng hợp `orders`, `order_items`, `dining_tables` | ✅ **`COMPLETED`** | [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart) — Có đủ Loading, Empty, Error + Retry. |
| `F-43` | Hiển thị KPI Đặt bàn chờ duyệt & Đặt bàn hôm nay ngay trên `DashboardPage` | ❌ Chưa vẽ thẻ UI | ✅ API đã trả `pending_reservations`, `today_reservations` | ✅ Đọc `reservations` | 🟠 **`PARTIAL`** | Dữ liệu đã có trong JSON `/dashboard/summary` nhưng UI bỏ qua (`BUG-26`). |
| `F-44` | 4 Báo cáo đối soát (`/orders`, `/payments`, `/range`, `/monthly`) | ✅ | ✅ `4` API `/reports/*` | ✅ Khớp `100%` MySQL (`4.445.476,00 ₫`) | ✅ **`COMPLETED`** | Đối soát chính xác tuyệt đối trên toàn bộ `28` đơn hoàn tất. |
| `F-45` | Tra cứu Nhật ký hoạt động (`activity_logs`) & Thẻ kho (`inventory_transactions`) | ❌ Không có UI | ❌ Chưa mở API `GET` | ✅ Backend tự ghi `52` log & giao dịch kho | 🟠 **`PARTIAL`** | Bảng chỉ ghi một chiều (Write-only Audit Sink), quản lý chưa xem được trên UI (`BUG-26`). |

---

### 2.8. Phân Hệ 8 — Bảo Mật, Nhân Sự, RBAC, Thùng Rác & Hệ Thống (`AD-01, AD-07`)

| Mã | Tên Chức năng | Có UI | Kết nối API | Lưu/Đọc DB | Trạng thái Cuối | Bằng chứng Kiểm chứng & Lỗi Liên quan |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| `F-46` | Đăng nhập JWT (`BCrypt`), khóa tự đăng ký `/register` & Rate-limit `/login` | ✅ | ✅ `POST /login`, `POST /register` (`403`) | ✅ Đọc `users`, `user_roles`, `role_permissions` | ✅ **`COMPLETED`** | Cần bổ sung cơ chế thu hồi JWT khi đăng xuất (`BUG-05`). |
| `F-47` | Quản lý Nhân viên (`/employees`): tạo mới, đổi mật khẩu, phân quyền & khóa TK | ✅ | ✅ `GET/POST/PUT /employees` | ✅ Ghi `users`, `user_roles` | ✅ **`COMPLETED`** | Khi khóa `is_active = 0`, token của nhân viên bị chặn `401` ngay lập tức. |
| `F-48` | Ma trận Phân quyền (`/roles`): bật/tắt 44 quyền cho `MANAGER` & `CASHIER` | ✅ | ✅ `GET/PUT /permissions` | ✅ Ghi `role_permissions` | ✅ **`COMPLETED`** | Cần đồng bộ 4 API bán hàng về dùng chung `role_permissions` (`BUG-06`). |
| `F-49` | Tạo vai trò tùy chỉnh mới (ví dụ `HOSTESS`, `WAITER`) & gán cho nhân viên | ⚠️ Thiếu UI `/roles` CRUD | ⚠️ UI chưa gọi `POST/DELETE /roles` | ⚠️ `POST/PUT /employees` chặn cứng ngoài 3 role gốc | 🟠 **`PARTIAL`** | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4400) chỉ nhận `ADMIN`, `MANAGER`, `CASHIER` (`BUG-23`). |
| `F-50` | Cấu hình Cửa hàng (`/store-settings`): thông tin thương hiệu, thuế, mở/đóng quán | 🔴 Trắng form + bẫy ghi đè | 🔴 **`GET /settings` sập `HTTP 500`** | ❌ Lỗi `Blob` chặn đọc; thiếu 2 cột UI; `PUT` rớt key mới | 🟠 **`PARTIAL` (`BROKEN` Tải)** | **Lỗi Nghiêm trọng Nhất Hệ thống (`BUG-01`)** tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584) & [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart). |
| `F-51` | Thùng rác Xóa mềm (`/void-reasons`): kiểm tra liên kết, Khôi phục & Xóa vĩnh viễn | ✅ | ✅ `4` API `/void-reasons*` | ✅ Đọc/Ghi `deleted_records` | ✅ **`COMPLETED`** | Cần thêm kiểm tra liên kết bảng `reservations` và bỏ ghép chuỗi `$tableName` (`BUG-13`, `BUG-29`). |
| `F-52` | Xuất bản sao lưu MySQL `.sql` (`GET/POST /backups`) từ Admin Dashboard | ✅ | ✅ `GET/POST /backups` | ✅ Ghi file `.sql` & `backup_logs` | ✅ **`COMPLETED`** | Cần đưa thư mục `backups/` ra ngoài chỉ mục Git (`BUG-02`). |
| `F-53` | Khôi phục CSDL từ tệp `.sql` (`POST /backups/restore`) + chạy lại `initDatabase` | ✅ | ✅ `POST /backups/restore` | ⚪ Không chạy đè DB sống khi Audit | ⚪ **`NOT VERIFIED`** | Đã xác minh logic mã nguồn [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4824-L4872); cần đóng kết nối `Db` trước khi nạp CLI (`BUG-17`). |


---

<!-- Nguồn thành phần 3/4: FINAL_BUG_REPORT.md -->

# FINAL BUG REPORT — DANH MỤC HỢP NHẤT TOÀN BỘ LỖI PHẦN MỀM (GIAI ĐOẠN 12)

> [!CAUTION]
> Tài liệu này hợp nhất và **khử trùng lặp 100%** tất cả các lỗi mã nguồn, API, cơ sở dữ liệu, luồng nghiệp vụ, lỗ hổng bảo mật, điểm nghẽn hiệu năng và khiếm khuyết UX/UI đã được chứng minh bằng thực nghiệm xuyên suốt **Giai đoạn 1–11**. Tổng cộng hệ thống có **`45` lỗi độc lập** (`3 CRITICAL` + `13 HIGH` + `19 MEDIUM` + `10 LOW`). Mọi lỗi đều có bằng chứng truy xuất trực tiếp tới tệp mã nguồn, dòng lệnh và kịch bản kiểm thử.

---

## 1. Bảng Thống Kê Tổng Hợp 45 Lỗi Theo Mức Độ & Miền Kỹ Thuật

| Mức độ Nghiêm trọng | Bảo mật (`Security`) | Backend, DB & Nghiệp vụ | Hiệu năng (`Performance`) | UX/UI, Responsive & Link | Công cụ, Code thừa & Tài liệu | **Tổng theo Mức độ** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| 🔴 **`CRITICAL` (Chí mạng — Chặn phát hành)** | `1` (`BUG-02`) | `1` (`BUG-01`*) | `1` (`BUG-03`) | *(Gộp trong `BUG-01`)* | `0` | **`3`** (`6.7%`) |
| 🟠 **`HIGH` (Cao — Lỗ hổng/Đứt luồng chính)** | `5` (`BUG-04..08`) | `5` (`BUG-09..13`) | *(Gộp trong `BUG-12`)* | `3` (`BUG-14..16`) | `0` | **`13`** (`28.9%`) |
| 🟡 **`MEDIUM` (Trung bình — Lệch dữ liệu/Ma sát)** | `2` (`BUG-28..29`) | `10` (`BUG-17..21`, `23..27`) | `3` (`BUG-30..32`) | `4` (`BUG-22`, `33..35`) | `0` | **`19`** (`42.2%`) |
| 🔵 **`LOW` (Thấp — Bảo trì/Chuẩn hóa)** | `1` (`BUG-38`) | `2` (`BUG-36..37`) | `0` | `2` (`BUG-39..40`) | `5` (`BUG-41..45`) | **`10`** (`22.2%`) |
| **TỔNG CỘNG** | **`9`** *(16 `SEC-*`)* | **`18`** | **`4`** *(+2 ở Backend/DB)* | **`9`** *(+1 ở `BUG-01`)* | **`5`** | **`45` (`100%`)** |

---

## 2. Nhóm Lỗi Mức `CRITICAL` (`3` Lỗi — Bắt Buộc Sửa Trước Mọi Hoạt Động Triển Khai)

### 🔴 `BUG-01` — `GET /settings` sập `HTTP 500` (`Instance of 'Blob'`) kết hợp bẫy ghi đè trắng dữ liệu trên `StoreSettingsPage`
- **Mã gốc Giai đoạn trước:** `BE-BUG-01` (GĐ 6), `UI-BUG-01` (GĐ 3–5), `E2E-14` (GĐ 8), `UX-ERR-01` (GĐ 10).
- **Module:** `APP-03` (`AD-07` Cấu hình Cửa hàng) & `APP-02` (`/#/store-settings`).
- **Bằng chứng thực nghiệm:**
  - Gọi `GET http://127.0.0.1:8083/api/settings` kèm Staff JWT trả về **`HTTP 500 Internal Server Error`** và mất toàn bộ CORS headers. Log Backend ghi rõ: `JsonUnsupportedObjectError: Converting object to an encodable object failed: Instance of 'Blob'`.
  - Tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4567-L4584), hàm đọc `SELECT setting_key, setting_value FROM store_settings` gán thẳng `r[1]` (kiểu `Blob` của driver `mysql1` cho cột `TEXT`) vào `Map` rồi gọi `jsonEncode` thay vì dùng helper `s(r[1])` như ở `GET /public/showcase`.
  - Tại [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart#L36-L86), khi `_load()` ném ngoại lệ `500`, toàn bộ `TextEditingController` giữ chuỗi rỗng `""`, nhưng **nút `"Lưu thay đổi"` vẫn sáng cho phép bấm** — nếu Quản trị viên bấm Lưu, `PUT /settings` sẽ ghi đè chuỗi rỗng xóa sạch tên, địa chỉ, hotline, email của nhà hàng đang chạy!

### 🔴 `BUG-02` — Lộ 4 tệp sao lưu CSDL (`.sql`) chứa `password_hash`, PII khách hàng & `client_token` trong Git Index cùng quyền `0644` trên `.env`
- **Mã gốc Giai đoạn trước:** `SEC-01` (GĐ 9), `REG-BUG-31` (GĐ 11 — bản vá `BUG-31` bị thủng).
- **Module:** Hạ tầng Bảo mật Kho mã & Triển khai (`MOD-SEC-SYS`).
- **Bằng chứng thực nghiệm:**
  - Chạy `git ls-files "*.sql"` xác nhận **4 tệp dump SQL** vẫn đang nằm trong chỉ mục Git (dù [.gitignore](file:///Users/aigen/Downloads/bai_thu-main/.gitignore#L51-L53) đã thêm `*.sql` về sau):
    1. [restaurant_2026-12-05T06-36-33-993975Z.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/backups/restaurant_2026-12-05T06-36-33-993975Z.sql) (cùng 2 bản ngày `02/12` và `03/12`): chứa bảng `users` (`password_hash`), `customers` (họ tên, SĐT, email), `orders` (`client_token` bí mật phiên khách) và `activity_logs`.
    2. [backup.sql](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/backup.sql#L73): bản dump PostgreSQL cũ chứa email cá nhân thật và mã băm SHA-256 không muối.
  - Ngoài ra toàn bộ thư mục `myapp/customer-web/node_modules/` bị theo dõi trong Git và tệp [myapp/.env](file:///Users/aigen/Downloads/bai_thu-main/myapp/.env) đang có quyền `0644` (`rw-r--r--`).

### 🔴 `BUG-03` — Gói `main.dart.js` (`3.39 MB`) của POS không nén `gzip`, bị ép `Cache-Control: no-store` và khóa cứng vào CDN `gstatic.com` ngoại mạng
- **Mã gốc Giai đoạn trước:** `PERF-01`, `PERF-02` (GĐ 10), `NET-DISC-03` (GĐ 11).
- **Module:** `APP-02` Hạ tầng Phân phối Web POS ([frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf)).
- **Bằng chứng thực nghiệm:**
  - Đo HTTP headers trực tiếp trên `http://127.0.0.1:8083/main.dart.js`: kích thước truyền tải nguyên thô **`3,552,860 Bytes` (`3.39 MB`)**, `Content-Encoding: identity` (do `frontend/nginx.conf` không bật `gzip on; gzip_types application/javascript`), kèm `Cache-Control: no-store, no-cache, must-revalidate, max-age=0` (`#L40-L43`), buộc máy thu ngân tải lại nguyên `3.39 MB` mỗi lần mở hoặc `F5`.
  - Đồng thời, bản build Flutter Web tải động `canvaskit.wasm` (`~1.5–2.5 MB`) và 5 bộ font từ `https://www.gstatic.com` / `fonts.gstatic.com` lúc khởi chạy: nếu nhà hàng bị rớt đường truyền Internet WAN ra ngoài (dù mạng LAN nội bộ giữa máy POS và Server vẫn thông), **quầy thu ngân POS sẽ treo màn hình trắng không thể mở đơn hay tính tiền**.

---

## 3. Nhóm Lỗi Mức `HIGH` (`13` Lỗi — Bảo Mật Nghiêm Trọng, Đứt Gãy Nghiệp Vụ Cốt Lõi & Vỡ Bố Cục Thao Tác)

| Mã Lỗi | Miền & Mã Gốc | Mô tả Lỗi, Bằng chứng Mã nguồn / Kiểm thử & Tác động Nghiệp vụ |
| :---: | :--- | :--- |
| **`BUG-04`** | **Security**<br>(`SEC-02`) | **Cổng công khai Customer Web (`0.0.0.0:8084`) proxy lộ toàn bộ đường dẫn `/api/*` của Admin Backend:** [customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L26-L33) cấu hình `location ^~ /api/ { proxy_pass http://backend:8080/; }` thay vì chỉ mở `/api/public/`. Gọi `GET :8084/api/employees` hoặc `POST :8084/api/login` từ Internet đi thẳng tới các API quản trị nội bộ. |
| **`BUG-05`** | **Security**<br>(`SEC-03`, `AUTH-12`) | **JWT nhân viên hạn 7 ngày không thu hồi được khi Đăng xuất, lộ JWT trên URL WebSocket log & có fallback `JWT_SECRET` cứng:** `POST /login` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2482)) cấp token 7 ngày không có `jti`/blacklist và không có API `/logout` (sau khi bấm Đăng xuất trên UI, gửi lại JWT cũ lên `/api/dashboard/summary` vẫn trả `200 OK`). Kết nối `/api/ws?token=<jwt>` ([realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart)) ghi nguyên văn JWT vào Nginx access log & Docker stdout. Hàm đọc `JWT_SECRET` (`#L20-L42`) vẫn cho phép rơi về chuỗi dev mặc định khi `APP_ENV != 'production'`. |
| **`BUG-06`** | **Security / RBAC**<br>(`SEC-04`, `REG-BUG-12`) | **4 API bán hàng/thanh toán/đổi bàn vượt rào bảng `role_permissions` & 3 API `/sessions/*` thiếu kiểm tra quyền:** `POST /orders` ([#L2530](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2530)), `POST /orders/<id>/checkout` ([#L2985](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2985)), `POST /tables/<id>/checkout` ([#L3035](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3035)) và `PUT /tables/<id>/status` ([#L3478](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3478)) kiểm tra cứng tên role `ADMIN\|MANAGER\|CASHIER` (vô hiệu hóa nút thu hồi quyền của Admin trên `/#/roles` và chặn mọi Custom Role mới). Các API `/sessions/*` (`#L2228-L2332`) không kiểm tra bất kỳ quyền nào. |
| **`BUG-07`** | **Security**<br>(`SEC-05`) | **Thiếu toàn bộ HTTP Security Headers & Mở cứng `Access-Control-Allow-Origin: *`:** Cả hai cổng HTML `:8084` và `:8083` đều trả `CSP: null`, `X-Frame-Options: null` (dễ bị nhúng Clickjacking), `X-Content-Type-Options: null`, `Referrer-Policy: null`, lộ `Server: nginx/1.31.10`; Backend [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L405) mở cứng `CORS: *`. |
| **`BUG-08`** | **Security**<br>(`SEC-06`, `SEC-08`) | **Rate Limiting dễ bị vượt qua bằng giả mạo `X-Real-IP` & Thiếu Rate-limit chống dò mã đặt bàn:** `_clientIpOf` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L91-L101)) tin tưởng mù quáng header `X-Real-IP` / `X-Forwarded-For` không kiểm tra IP proxy; `GET /public/reservations/<code>` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1456-L1493)) không có rate-limit, phân biệt mã `404` vs `403` cho phép quét cạn không gian mã 6 số `RSV-xxxxxx`, và chấp nhận khớp `endsWith` 8 chữ số cuối SĐT. |
| **`BUG-09`** | **Business Logic**<br>(`FE-BUG-02`, `BL-GAP-01`) | **Chặn thực khách đang dùng bữa tại bàn (`OCCUPIED` / `RESERVED`) gọi thêm món lượt 2:** Sau khi khách tại bàn `T1` gửi đơn lượt 1 thành công, bàn chuyển sang `OCCUPIED`. Khi khách muốn gọi thêm đồ uống/tráng miệng, [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L71) lọc `t.status === 'AVAILABLE'` làm ẩn mất bàn `T1`, và Backend `POST /public/orders` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5574)) cũng từ chối `409 Conflict` thay vì cho phép chủ phiên `X-Client-Token` của bàn đó gọi bồi món! |
| **`BUG-10`** | **Business Logic / DB**<br>(`BL-GAP-02`, `BL-GAP-08`, `DATA-ANOM-01`) | **Đứt gãy liên hoàn Đặt bàn → Nhận bàn POS → Thanh toán:** (1) `POST /reservations/<id>/seat` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1318)) tạo đơn `POS-RSV-*` nhưng không sao chép `reservations.client_token` sang `orders.client_token` (`NULL`), khiến khách tra cứu chính mã hóa đơn của mình bị chặn **`403 Forbidden`**; (2) `POST /tables/<id>/checkout` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3031-L3140)) hoàn tất đơn `COMPLETED` và trả bàn về `AVAILABLE` nhưng **quên cập nhật `reservations.status` từ `SEATED` sang `COMPLETED`** (bằng chứng sống trong DB: phiếu `RSV-531075` vẫn kẹt ở `SEATED` dù đơn `order_id=51` đã thu `772.200 ₫`!). |
| **`BUG-11`** | **Business Logic / POS**<br>(`BL-GAP-06`, `E2E-09`) | **Thiếu hoàn toàn chức năng Hủy đơn `OPEN` hoặc Hủy/Giảm món đã lưu xuống POS:** Khi khách đổi ý rời bàn hoặc thu ngân bấm lưu nhầm bàn, toàn bộ `120` API và giao diện POS `/layout` không có hành động chuyển đơn `OPEN → CANCELLED` để trả lại tồn kho tạm giữ và giải phóng bàn `OCCUPIED → AVAILABLE` (thu ngân buộc phải thanh toán giả làm sai lệch doanh thu). |
| **`BUG-12`** | **Backend / Concurrency**<br>(`BE-BUG-02`, `BL-GAP-03`, `FE-BUG-06`) | **Đơn kết nối MySQL toàn cục (`Db._tail`) & Thiếu khóa cạnh tranh khi Nhận bàn đặt trước:** Toàn bộ Backend chạy trên 1 socket `MySqlConnection` duy nhất nối chuỗi qua `Future _tail` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L118-L216)). Đồng thời `POST /reservations/<id>/seat` (`luxury_module.dart#L1265`) kiểm tra trạng thái phiếu ngoài transaction mà không khóa `FOR UPDATE` phiếu lẫn tồn kho `products`, kết hợp [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L244) không khóa nút bấm đúp gây bắn 2 request song song báo lỗi chồng chéo. |
| **`BUG-13`** | **Database / Soft-Delete**<br>(`DB-BUG-03`, `E2E-15`) | **Xóa mềm (`deleted_at`) đụng độ ràng buộc `UNIQUE` cứng & Kiểm tra liên kết bỏ sót bảng `reservations`:** Các bảng `products(product_code)`, `categories(category_name)`, `dining_tables(area_id, table_name)`, `customers(phone)`, `coupons(coupon_code)` đặt `UNIQUE` không xét `deleted_at`, làm khóa khả năng tạo lại mã/SĐT đã xóa mềm. Ngoài ra `inspectEntityRelations` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3871-L3956)) không kiểm tra bảng `reservations` trước khi cho phép xóa vĩnh viễn Bàn, Khu vực hoặc Khách hàng. |
| **`BUG-14`** | **Frontend / CRM**<br>(`UI-BUG-02`, `E2E-13`) | **Hộp thư Liên hệ Admin (`/#/contacts`) bị liệt hoàn toàn chức năng Sửa trạng thái xử lý:** Tại [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L119) (`#L621-L625`), bản đồ `_enumValues['status']` gán cứng tập giá trị của Bàn ăn (`AVAILABLE, OCCUPIED, RESERVED, DISABLED`) áp chung cho mọi bảng có cột tên `status`, chặn đứng việc lưu trạng thái liên hệ (`NEW, READ, REPLIED, ARCHIVED`); trang còn hiện thừa nút `+ Thêm mới` và Backend `PUT /contacts/<id>` không lưu `replied_by`. |
| **`BUG-15`** | **UX/UI / Responsive**<br>(`UI-P1-01`, `UI-P1-02`) | **Tràn bảng cắt mất nút `Sửa/Xóa` trên `/products` ở Desktop `1440px` & Mất cột Hóa đơn POS trên Laptop `1280×800`:** (1) Bảng 12 cột trên `/#/products` ([crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart)) rộng vượt khung ngay cả ở `1440×900`, cắt đứt cột `Tồn kho` và giấu cột `Thao tác (Sửa/Xóa)` ra ngoài màn hình mà không ghim phải; (2) Trên POS `/#/layout` ở Laptop thu ngân chuẩn `1280×800`, Sidebar chiếm cứng `272px` không thu gọn được làm vùng nội dung chỉ còn `1008px < 1120px` ([design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L20)), đánh sập khung Hóa đơn bên phải thành thanh ẩn dưới đáy. |
| **`BUG-16`** | **UX/UI / Mobile Touch**<br>(`UI-P0-03`, `UI-P0-04`) | **Vùng chạm `13×13 px`, lỗi Auto-Zoom iOS trên `CartDrawer` & Che khuất nút Đặt bàn trên Mobile `360×800`:** (1) Nút `-` / `+` trong [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L312-L328) chỉ rộng **`13×13 px`** (nhỏ hơn 11 lần chuẩn diện tích `44×44 px`), nút xóa rộng `15px`; (2) Ô ghi chú món đặt `fontSize: '0.78rem'` (`12.48px`) không có class `.field-input` làm iOS Safari tự động phóng to lệch màn hình; (3) Trên `/reservation` ở `360×800`, thanh nổi `MobileBottomDock` + `ScrollTopOrb` đè trực tiếp lên nút CTA `"XÁC NHẬN ĐẶT BÀN NGAY"`. |

---

## 4. Nhóm Lỗi Mức `MEDIUM` (`19` Lỗi — Toàn Vẹn Giao Dịch, Đồng Bộ State, UX & Tối Ưu Hóa)

| Mã Lỗi | Miền & Mã Gốc | Tóm tắt Bằng chứng Kỹ thuật & Vị trí Mã nguồn |
| :---: | :--- | :--- |
| **`BUG-17`** | **Backend Transactions**<br>(`REG-BUG-09`, `BE-BUG-05`) | `POST /tables/<id>/checkout` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3063)) gọi `_checkoutOrderTx` rời rạc từng đơn trong vòng lặp (nếu đơn thứ 2 lỗi, đơn thứ 1 đã `COMMIT` không rollback được); 4 API ghi nhiều bước (`POST /employees`, `POST /reservations`, `DELETE /roles`, `PUT /settings`) chưa bọc trong `db.tx()`; `/backups/restore` nạp CLI khi socket `Db` vẫn đang mở. |
| **`BUG-18`** | **Data Integrity**<br>(`DATA-ANOM-02`) | `POST /public/orders` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5698)) không truyền cột `order_source`, khiến MySQL gán mặc định `'POS'` cho toàn bộ **`23/23` đơn khách đặt từ Web (`KH-*`)** và gán nhầm `cashier_id = 1`, làm mất khả năng thống kê tỷ trọng doanh thu Online vs Tại quầy. |
| **`BUG-19`** | **Backend API Semantics**<br>(`BE-BUG-07`, `DB-QUERY-04`) | `16` endpoint `PUT /<crud>/<id>` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1596-L1620)) không kiểm tra `res.affectedRows == 0`, luôn trả `HTTP 200 {"ok": true}` kể cả khi ID không tồn tại (`999999`) hoặc đã bị xóa mềm; `PUT /reservations/<id>` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1184-L1262)) âm thầm bỏ qua mọi sửa đổi `guest_name`, `guest_phone`, `dietary_notes`, `special_requests`. |
| **`BUG-20`** | **Business Logic**<br>(`BL-GAP-04`, `FE-BUG-04`) | `_computeReservationAvailability` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L473-L580)) cộng dồn tổng `48` ghế xuyên cả Trong nhà + Phòng VIP + Sân vườn nên báo `available: true` cho đoàn `party_size = 30`; trên Admin [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L338-L462), modal tạo lịch chỉ cho chọn số chẵn `[2..12]` và tự đóng modal trước khi chờ kết quả API. |
| **`BUG-21`** | **Cart & Promo State**<br>(`FE-BUG-03`, `05`, `10`, `BL-GAP-07`) | (1) Cả [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx#L93) lẫn `_posCart` trên POS gộp chung dòng món cùng `product_id` dù khách chọn 2 độ chín/ghi chú khác nhau; (2) Giá/tồn kho trong `sessionStorage` không làm mới khi Admin đổi giá/Giờ vàng & mất `selectedCouponCode` khi `F5`; (3) Món đặt trước kèm bàn lưu giá gốc bỏ qua Giờ vàng; (4) Nút `Lưu đơn` POS ([sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L697-L700)) rớt coupon khi giỏ lẻ `< min_order` dù tổng bàn đã đủ; (5) `addItem` đọc cờ `added` bất đồng bộ trong `setItems` của React 19. |
| **`BUG-22`** | **Navigation & Links**<br>(`NAV-BUG-01..03`, `07`) | (1) Nút `"← Trang chủ"` trên [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L227-L244) bị vòng lặp chết về `/login`; (2) Pill mã đơn `KH-xxxx` trên [Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L177-L186) sang `/menu` không mở `CartDrawer` (và `RSV-xxxxxx` không mở tab `LOOKUP`); (3) Ảnh Không gian trên [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L371-L379) hiện con trỏ `"ĐẶT KHU NÀY"` nhưng bấm không chạy; (4) Nút `"Mở đơn POS"` từ Đặt bàn sang `/layout` không truyền `?table_id=`. |
| **`BUG-23`** | **Admin RBAC UI Sync**<br>(`FE-BUG-07`, `NAV-BUG-04`) | `GET /me` không trả mảng `permissions` và Frontend không làm mới quyền sau lúc đăng nhập; các nút tắt `/reservations`, tab đáy `/products`/`/tables` ([app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart)), nút `"Bố trí nút bán"` POS và nút `"Lưu"` cài đặt không ẩn theo quyền RBAC động; `POST/PUT /employees` chặn gán Custom Role mới tạo. |
| **`BUG-24`** | **Error & Network UX**<br>(`FE-BUG-01`, `NET-DISC-01`) | `StoreContext.error` ([StoreContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/StoreContext.tsx#L87)) không được trang nào hiển thị (khi rớt mạng, `/menu` báo nhầm *"Không tìm thấy món khớp bộ lọc"*, còn `/reservation` nuốt lỗi trong `catch {}`); hàm `requestJson` tại [api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts#L80) không có `AbortController` timeout. |
| **`BUG-25`** | **Admin UI Field Gaps**<br>(`MOD-GAP-02`, `03`, `NAV-BUG-06`) | Thiếu ô nhập trên Admin UI cho các cột Backend/DB đã có: `StoreSettingsPage` thiếu `tagline`, `opening_hours`; `/areas` thiếu `ambiance_tag`, `image_url`; `/events` thiếu `cta_text`, `cta_link` & `_required`; `/products` & `/reviews` render `is_featured`/`is_approved` thành ô chữ thô thay vì Switch; SĐT Admin giới hạn `15` số so với `20` số của Customer Web; chưa có UI gắn `product_spices` & `product_images`. |
| **`BUG-26`** | **Unconnected Ops UI**<br>(`BL-GAP-10`, `F-26`, `F-43`, `F-45`) | Backend đã cài đặt đầy đủ `3` API Ca làm việc (`/sessions/current`, `/open`, `/close`) và tự động ghi `inventory_transactions` + `activity_logs`, nhưng Frontend POS/Admin chưa có giao diện Mở/Đóng ca và màn hình tra cứu thẻ kho/nhật ký; `DashboardPage` chưa hiển thị `pending_reservations` & `today_reservations`. |
| **`BUG-27`** | **DB Schema & Pagination**<br>(`DB-BUG-01`, `02`, `FE-BUG-09`) | Trôi dạt Schema trên MySQL sống: thiếu `6` index đã khai báo trong hàm `init`, thiếu index `deleted_at` trên `15` bảng xóa mềm, thiếu `8` khóa ngoại vật lý (`orders.cashier_id`, `orders.session_id`, ...); `crud()` dùng `SELECT * ... LIMIT 500` không có phân trang `?page=&limit=` khiến bảng Admin ẩn toàn bộ dữ liệu từ bản ghi `501` trở đi. |
| **`BUG-28`** | **Container & Stream DoS**<br>(`SEC-07`, `SEC-11`) | Container `restaurant_backend` ([backend/Dockerfile](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/Dockerfile)) chạy dưới quyền `uid=0(root)` bằng `dart run` JIT; hàm `readJson()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L420-L423)) gọi `r.readAsString()` nạp toàn bộ stream vào RAM không giới hạn byte trước khi kiểm tra dung lượng. |
| **`BUG-29`** | **PII, Error & Identifier**<br>(`SEC-09`, `SEC-10`, `SEC-12`) | `CASHIER` được cấp quyền tải toàn bộ danh bạ PII `customers` & `contacts`; nhiều nhánh `catch` trong `crud()` và `/backups` trả nguyên văn chuỗi ngoại lệ SQL/CLI `$e` ra JSON; `/void-reasons/<id>` ghép trực tiếp `$tableName`/`$pkCol` đọc từ bảng `deleted_records` thay vì tra từ hằng số mã nguồn. |
| **`BUG-30`** | **Customer Load Perf**<br>(`PERF-03`, `04`, `05`) | [BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx#L23-L35) khóa cứng màn hình `1,550 ms` bằng `setTimeout` giả lập dù API phản hồi `< 5ms`; [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L24-L27) tải `14` tệp font `.woff2`; nhiều component chèn lặp `~36.3 KB` thẻ `<style>` inline trong JSX. |
| **`BUG-31`** | **Image Optimization**<br>(`IMG-01`, `02`, `03`) | `0%` thẻ `<img>` trên Customer Web có `srcset`/`sizes` (Mobile `360px` phải tải ảnh `w=1200`–`2000`); ảnh Hero LCP thiếu `fetchpriority="high"`; `POST /uploads/image` nhận ảnh tới `5 MB` phục vụ nguyên gốc mà không nén WebP hay sinh thumbnail cho lưới POS. |
| **`BUG-32`** | **Animation CPU/GPU**<br>(`ANIM-01`, `02`, `03`) | [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx#L66-L77) chạy vòng lặp `requestAnimationFrame` 60fps vô tận kể cả khi chuột đứng yên; [SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx#L48-L111) chặn sự kiện `wheel` (`passive: false`) kèm duyệt `getComputedStyle` liên tục; lớp nhiễu `body::after` phủ đè nhiều tầng `backdrop-filter`. |
| **`BUG-33`** | **Ordering & POS Table UX**<br>(`UX-FLOW-01`, `UX-POS-02`) | [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx#L86-L87) tự động mở `CartDrawer` che kín thực đơn sau mỗi lần thêm 1 món; trên POS `/layout` ở `768px`/`360px`, thẻ bàn cắt `ellipsis` ở cuối chuỗi thành `"Bàn Thượng U..."` / `"Phòng VIP Bor..."`, che mất số thứ tự bàn `G-01`/`G-02`! |
| **`BUG-34`** | **Contrast & Accessibility**<br>(`UI-COLOR-01`, `UI-P1-03`) | Nút chính `#059669` chữ trắng trên toàn bộ Admin/POS ([design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L402)) chỉ đạt tương phản **`3.77:1`** (`< 4.5:1` WCAG AA); Flutter Web tắt ngữ nghĩa `flt-semantics`, khóa zoom `user-scalable=no` và đặt `lang="en-US"`; `DishDetailModal`/`CartDrawer` thiếu Focus Trap & `aria-label` trên một số ô nhập. |
| **`BUG-35`** | **Brand Consistency**<br>(`UI-CONSIST-01`) | Trang `/login` hiển thị thương hiệu *"L'Âme & Lửa"*, nhưng ngay khi vào trong thì Sidebar ([app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L133)) và `<title>` ghi cứng `"Restaurant POS"` với tông màu xanh lá tách rời hoàn toàn khỏi nhận diện nhà hàng. |

---

## 5. Nhóm Lỗi Mức `LOW` (`10` Lỗi — Kiến Trúc Bảo Trì, Dọn Dẹp Mã Thừa & Chuẩn Hóa Công Cụ)

| Mã Lỗi | Miền & Mã Gốc | Tóm tắt Bằng chứng Kỹ thuật & Vị trí Mã nguồn |
| :---: | :--- | :--- |
| **`BUG-36`** | **Backend Architecture**<br>(`BE-BUG-09`, `10`) | Toàn bộ `120` API viết nguyên khối trong 2 tệp (`8,160` LOC: `server.dart` + `luxury_module.dart`) không tách lớp Controller/Service/Repository/DTO; vỏ bọc JSON phản hồi chưa đồng nhất giữa `List` trần và `{"items": [...]}`; không hỗ trợ `PATCH`. |
| **`BUG-37`** | **DB Hygiene & Seed**<br>(`DB-DEAD-01`, `BL-GAP-12`) | `4` bảng DB không được bất kỳ API nào truy cập (`schema_versions`, `void_reasons`, `order_item_voids`, `refunds`); hàm `seed()` chạy `INSERT IGNORE` mỗi lần bật server làm `AUTO_INCREMENT` của `permissions` nhảy lên `1180`; báo cáo `/reports/orders` lọc theo `created_at` trong khi `/reports/payments` lọc theo `paid_at` (dễ lệch đơn vắt qua `00:00`). |
| **`BUG-38`** | **Security Hardening**<br>(`SEC-13..16`) | [auth_store.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/auth_store.dart#L62) viết `if (r.isEmpty \|\| r == 'ADMIN') return true;` ở tầng UI; chính sách mật khẩu chỉ yêu cầu `>= 6` ký tự; chưa chặn scheme `javascript:` trên `cta_link`; ảnh upload giữ nguyên metadata GPS EXIF & chưa có rate-limit riêng. |
| **`BUG-39`** | **Typography & Search**<br>(`UI-TYPE-01`, `FE-BUG-08`) | `18` selector CSS trên Customer Web dùng cỡ chữ `< 12px` (`9.92px–11.84px`, gồm nhãn `MobileBottomDock` `10.88px`); ô tìm kiếm `/menu` cao `26px` và ẩn nút xóa nhanh; tìm kiếm cả 2 Frontend phân biệt dấu tiếng Việt; `ReservationsPage` bắt nhấn `Enter` mới lọc. |
| **`BUG-40`** | **Routing & Labels**<br>(`NAV-BUG-05`, `08`) | Thiếu trang `404` chuẩn (`errorBuilder` trên Admin văng `GoException` tiếng Anh khi `ADMIN` mở URL lạ, còn Customer Web redirect trắng về `/`); tham số `?with_preorder=1` không tự chuyển về tab `BOOK` khi đang đứng sẵn ở `/reservation`; nhãn POS ghi `"Đồng bộ 5s"` trong khi timer chạy `15s`. |
| **`BUG-41`** | **Dead Code & Relics**<br>(`MOD-DEAD-01`, `06`) | Hơn `5,200` dòng UI Flutter cũ không còn đường dẫn truy cập ([landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart), [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart), nhánh `registerMode`), gói thừa `material_ui`, cùng tàn dư thư mục gốc (`/login_app/`, `/docker-compose.yml` MS SQL cũ). |
| **`BUG-42`** | **Nginx & Windows Stub**<br>(`MOD-STUB-04`) | [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf) thiếu rule proxy trực tiếp `/public/uploads/*` (trả `404` nếu mở URL ảnh gốc trên `:8083`); `myapp/frontend/windows/runner` chưa đăng ký `MethodChannel('app.pos/local_image_picker')`. |
| **`BUG-43`** | **Linting & Static Config**<br>(`STAGE11-LINT`) | `flutter analyze` báo `39` cảnh báo `info` (`deprecated_member_use` trên `Radio` và `DropdownButtonFormField.value` ở Flutter `3.50.1`); `customer-web` chưa cài cấu hình ESLint; `backend/pubspec.yaml` chưa khai báo `lints` / `analysis_options.yaml`. |
| **`BUG-44`** | **Test Suite Isolation**<br>(`STAGE11-TEST-ISO`) | `customer-web` có `0` bài unit/component test (chưa có Vitest); 2 bài integration test của Backend ([p0_critical_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/p0_critical_test.dart), [e2e_luxury_sync_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/test/e2e_luxury_sync_test.dart)) trỏ mặc định vào DB thật `restaurant_pos` thay vì schema kiểm thử độc lập `restaurant_pos_test`; 2 bài widget test Flutter đang test 2 trang cũ đã gỡ route. |
| **`BUG-45`** | **Documentation Drift**<br>(`MOD-DOC-07`) | [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md), [myapp/README.md](file:///Users/aigen/Downloads/bai_thu-main/myapp/README.md) và `manifest.json` chưa cập nhật theo kiến trúc 2 Frontend (`:8084` Customer Web + `:8083` Admin/POS) và danh sách biến môi trường bảo mật bắt buộc khi lên Production. |


---

<!-- Nguồn thành phần 4/4: RELEASE_READINESS_REPORT.md -->

# RELEASE READINESS REPORT — BÁO CÁO ĐÁNH GIÁ MỨC ĐỘ SẴN SÀNG TRIỂN KHAI (GIAI ĐOẠN 12)

> [!CAUTION]
> **KẾT LUẬN GO / NO-GO CUỐI CÙNG: `NO-GO` — CHƯA SẴN SÀNG CHO KHÁCH HÀNG & NHÀ HÀNG VẬN HÀNH THƯƠNG MẠI (PRODUCTION)**
>
> Hệ thống **"L'Âme & Lửa"** hiện đạt mức độ hoàn thiện **Staging / Demo Trình Diễn Nghiệp Vụ (`~78%`)**, với chất lượng thẩm mỹ giao diện khách hàng rất cao, độ chính xác số học tài chính khớp tuyệt đối `100%` (`4.445.476,00 ₫`) và đồng bộ WebSocket 2 chiều mượt mà. **Tuy nhiên, hệ thống tuyệt đối CHƯA ĐỦ ĐIỀU KIỆN mở cửa phục vụ khách hàng thật và vận hành thu ngân thực tế** cho đến khi đóng toàn bộ **`3` lỗi `CRITICAL`** và **`9` chốt chặn `HIGH` bắt buộc** dưới đây.

---

## 1. Bảng Chấm Điểm Mức Độ Sẵn Sàng Theo Từng Hạng Mục

| Hạng mục Đánh giá | Mức độ Sẵn sàng | Phán quyết | Lý do Cốt lõi Từ Bằng chứng Thực nghiệm |
| :--- | :---: | :---: | :--- |
| **1. Duyệt Thực đơn, Trải nghiệm Thương hiệu & Đặt bàn Lượt đầu (`APP-01`)** | `86%` | 🟡 **Gần sẵn sàng** | Giao diện sang trọng, tìm/lọc mượt, đặt bàn & nhận mã `RSV-XXXXXX` tốt; nhưng nút `-`/`+` trên điện thoại chỉ `13×13 px`, bị đè nút CTA ở màn `360px` và nuốt thông báo khi mất mạng. |
| **2. Gọi Món Tại Bàn & Khép kín Vòng đời Phục vụ (`APP-01 ↔ APP-02`)** | `62%` | 🔴 **CHƯA SẴN SÀNG** | Khách đang ngồi ăn (`OCCUPIED`) bị chặn `409` không thể gọi thêm món lượt 2; khách đặt bàn sau khi nhận bàn không xem được hóa đơn (`403`); thanh toán xong phiếu đặt bàn vẫn treo ở `SEATED`; thu ngân không thể hủy đơn nhập nhầm. |
| **3. Vận hành Quầy Thu ngân POS & Quản trị Danh mục (`APP-02`)** | `65%` | 🔴 **CHƯA SẴNG SÀNG** | Trang Cấu hình quán `/store-settings` sập `500` kèm bẫy xóa trắng dữ liệu; trang Hộp thư liên hệ `/contacts` hỏng nút Lưu; bảng `/products` cắt mất nút `Sửa/Xóa` ở `1440px`; Laptop POS `1280px` mất cột Hóa đơn; tải thô `3.39 MB` mỗi lần F5 và **tê liệt trắng màn hình nếu nhà hàng đứt cáp Internet WAN**. |
| **4. Độ ổn định Backend & Toàn vẹn Dữ liệu MySQL (`APP-03 & DB-01`)** | `75%` | 🟠 **Cần gia cố** | `119/120` API chạy không crash và báo cáo khớp tiền 100%, nhưng toàn hệ thống đi qua 1 kết nối MySQL đơn (`Db._tail`), thanh toán gộp bàn chưa nguyên tử 1 transaction, `23/23` đơn khách Web lưu sai `order_source='POS'` và xóa mềm khóa cứng `UNIQUE`. |
| **5. Bảo mật Hạ tầng, Phiên Đăng nhập & Bảo vệ PII (`Security`)** | `52%` | 🔴 **CHƯA SẴN SÀNG** | 4 tệp `.sql` chứa hash mật khẩu & SĐT khách nằm trong Git; cổng công khai `:8084` proxy lộ toàn bộ `/api/*` của Admin; JWT 7 ngày không thu hồi được khi đăng xuất và bị ghi vào log qua `/ws?token=...`; thiếu CSP/`X-Frame-Options` và mở `CORS: *`. |

---

## 2. Trả Lời Trung Thực Hai Câu Hỏi Trọng Tâm Trước Triển Khai

### Câu hỏi 1: *"Website hiện tại đã sẵn sàng cho khách hàng sử dụng chưa?"*
- **Trả lời thẳng thắn:** **CHƯA SẴN SÀNG.**
- **Vì sao chưa thể đưa vào phục vụ khách hàng thật ngay hôm nay?**
  1. **Tại bàn ăn của thực khách:** Trong thực tế nhà hàng Fine Dining, một bàn khách luôn gọi khai vị/món chính trước rồi gọi thêm rượu vang hoặc tráng miệng giữa bữa. Hiện tại, ngay sau đơn đầu tiên, bàn chuyển sang `OCCUPIED` và website **khóa cứng không cho chính bàn đó gọi thêm món lượt 2** (`BUG-09`). Trên điện thoại, nút tăng/giảm món trong giỏ chỉ rộng `13×13 px` cực dễ bấm trượt (`BUG-16`), và nếu khách đặt bàn trước được Lễ tân xếp vào bàn thì khách không thể mở xem hóa đơn của mình do lỗi `403` (`BUG-10`).
  2. **Tại quầy Thu ngân & Quản lý:** Nếu đường truyền cáp quang Internet của nhà hàng gặp sự cố (dù Wi-Fi/LAN nội bộ vẫn hoạt động), màn hình POS `:8083` không tải được CanvasKit từ Google CDN nên **đứng hình hoàn toàn, không thể tính tiền cho khách** (`BUG-03`). Nếu nhân viên nhập nhầm bàn, hệ thống **không có nút Hủy đơn mở** (`BUG-11`). Nguy hiểm hơn, nếu Quản trị viên mở trang *Cài đặt cửa hàng* (đang bị lỗi `500` làm trống ô nhập) và vô tình bấm *Lưu*, toàn bộ thông tin tên quán, địa chỉ, hotline trên trang chủ khách hàng sẽ bị xóa trắng (`BUG-01`).
  3. **Về an toàn dữ liệu khách hàng:** Việc mở cổng `:8084` ra Internet với cấu hình Nginx hiện tại sẽ phơi toàn bộ các endpoint quản trị `/api/*` ra mạng công cộng (`BUG-04`), đồng thời 4 bản sao lưu CSDL chứa thông tin khách hàng thật đang nằm trong lịch sử kho Git (`BUG-02`).

---

### Câu hỏi 2: *"Nếu chưa, những điều kiện nào bắt buộc phải hoàn thành trước khi triển khai?"*

Để chuyển trạng thái từ **`NO-GO`** sang **`GO FOR PRODUCTION`**, đội ngũ kỹ thuật **bắt buộc phải hoàn thành và vượt qua kiểm thử hồi quy 12 Điều kiện Cổng Phát hành (`Release Gates RG-01` → `RG-12`)** sau đây (tương ứng với **Đợt 0 + các nhiệm vụ cốt lõi Đợt 1 & Đợt 2** trong [IMPROVEMENT_ROADMAP.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/IMPROVEMENT_ROADMAP.md)):

| Mã Gate | Điều kiện Bắt buộc Hoàn thành Trước Khi Go-Live | Nhiệm vụ Tương ứng | Tiêu chuẩn Nghiệm thu (`Pass Gate`) |
| :---: | :--- | :---: | :--- |
| **`RG-01`** | **Sửa dứt điểm lỗi `GET /settings -> 500` & Khóa bẫy ghi đè rỗng trên `StoreSettingsPage`** | `TASK-01` (`BUG-01`) | `GET /api/settings` trả `200 OK` đủ 10 trường UTF-8; khi lỗi mạng, nút `"Lưu thay đổi"` bị khóa hoàn toàn. |
| **`RG-02`** | **Xóa sạch tệp `.sql` / `node_modules` khỏi Git, bảo mật `.env` (`0600`) & thay mới `JWT_SECRET` / mật khẩu Admin** | `TASK-02` (`BUG-02`) | `git ls-files "*.sql"` = `0`; thư mục `backups/` tách ra Volume ngoài kho mã; không còn fallback `JWT_SECRET` yếu. |
| **`RG-03`** | **Bật nén `gzip` trên Nginx POS, sửa `Cache-Control` & tự host CanvasKit/Font để POS chạy được Offline LAN** | `TASK-03` (`BUG-03`) | `main.dart.js` nén còn `< 950 KB`; ngắt Internet WAN bên ngoài vẫn mở và thanh toán được trên POS `:8083`. |
| **`RG-04`** | **Chặn lộ `/api/*` Admin trên cổng công khai `:8084`, siết `CORS` theo domain thật & gắn đủ Security Headers** | `TASK-04` (`BUG-04`, `07`) | `:8084/api/employees` trả `404` ngay tại Nginx; có đủ `CSP`, `X-Frame-Options: DENY`, `nosniff`, `HSTS` (qua HTTPS). |
| **`RG-05`** | **Thu hồi được phiên JWT ngay khi Đăng xuất & bỏ truyền Bearer JWT dài hạn trên URL `/api/ws?token=`** | `TASK-05` (`BUG-05`) | Token vừa đăng xuất gọi lại API bị chặn `401` tức thì; log Nginx/Docker không chứa JWT của nhân viên. |
| **`RG-06`** | **Đồng bộ kiểm tra bảng `role_permissions` trên toàn bộ API bán hàng, thanh toán, đổi bàn & ca thu ngân** | `TASK-06` (`BUG-06`) | Thu hồi quyền trên `/#/roles` có hiệu lực chặn `403` ngay trên cả `POST /orders`, `checkout`, `tables/status` và `/sessions/*`. |
| **`RG-07`** | **Chống giả mạo `X-Real-IP`, áp Rate-Limit chống dò mã đặt bàn `RSV-*`, giới hạn stream `readJson` & chạy container non-root** | `TASK-07` (`BUG-08`, `28`, `29`) | Quét mã đặt bàn bị chặn `429`; payload quá khổ bị cắt sớm `413`; container Backend không chạy dưới `uid=0(root)`. |
| **`RG-08`** | **Cho phép khách đang ngồi tại bàn (`OCCUPIED`/`RESERVED`) gọi thêm món lượt 2 bảo mật theo phiên & lưu đúng `order_source='CUSTOMER_WEB'`** | `TASK-08` (`BUG-09`, `18`) | Chủ bàn gọi bồi món lượt 2, lượt 3 gộp vào đơn đang mở thành công; thiết bị lạ ngoài bàn bị chặn `403`. |
| **`RG-09`** | **Khép kín vòng đời Đặt bàn → Nhận bàn POS → Thanh toán (`SEATED → COMPLETED`) & truyền `client_token`** | `TASK-09` (`BUG-10`) | Khách xem được đơn `POS-RSV-*` (`200 OK`); thu ngân thanh toán xong phiếu đặt bàn tự chuyển `COMPLETED`. |
| **`RG-10`** | **Bổ sung chức năng Hủy đơn `OPEN` & Hủy món có ghi lý do trên POS để giải phóng bàn và hoàn kho giữ chỗ** | `TASK-10` (`BUG-11`) | Thu ngân hủy được đơn nhập nhầm kèm lý do, bàn tự về `AVAILABLE` mà không phải thanh toán giả. |
| **`RG-11`** | **Thiết lập MySQL Connection Pool, bọc 1 Transaction nguyên tử cho thanh toán cả bàn & sửa khóa `UNIQUE` xóa mềm** | `TASK-11`, `13` (`BUG-12`, `13`, `17`) | Chịu tải đa kết nối thực sự; lỗi giữa chừng khi thanh toán bàn được rollback 100%; tạo lại được mã đã xóa mềm. |
| **`RG-12`** | **Sửa lỗi cắt khuất nút trên Admin `/products`, giữ cột Hóa đơn POS ở `1280px`, mở khóa form `/contacts` & chuẩn hóa vùng chạm Mobile `44×44 px`** | `TASK-12`, `15`, `16` (`BUG-14`, `15`, `16`) | Thao tác mượt trên cả Desktop `1440px`, Laptop POS `1280px`, Tablet `768px` và điện thoại khách `360px–390px`. |

---

## 3. Lộ Trình Mở Cửa An Toàn Đề Xuất Sau Khi Đạt 12 Release Gates

1. **Bước 1 — Hoàn tất Đợt 0 + Đợt 1 + 2 nhiệm vụ UX trọng tâm Đợt 2 (`RG-01` → `RG-12`):** Chạy lại toàn bộ `50` kịch bản trong [TEST_CASES.md](file:///Users/aigen/.gemini/antigravity/brain/4698ebe9-d9d4-4649-a78b-57c49a42ce46/TEST_CASES.md) trên môi trường `restaurant_pos_test` độc lập cho tới khi đạt `0` lỗi `CRITICAL` và `0` lỗi `HIGH`.
2. **Bước 2 — Triển khai Soft-Launch / Vận hành Thử nghiệm Nội bộ (3–5 ngày tại nhà hàng):** Cấu hình HTTPS/TLS ở tầng Reverse Proxy biên, kích hoạt lịch tự động sao lưu MySQL hàng đêm ra ổ lưu trữ tách biệt, diễn tập rút cáp WAN để nghiệm thu POS Offline LAN và vận hành song song cho 5–10 bàn khách mời.
3. **Bước 3 — Go-Live Chính thức (Production) & Tiếp tục Đợt 3:** Mở rộng phục vụ toàn bộ thực khách, đồng thời triển khai tiếp `TASK-20` → `TASK-24` (phân trang server-side lớn, giao diện Mở/Chốt ca tiền mặt `work_sessions`, tra cứu thẻ kho và tái cấu trúc mô-đun Backend) để bảo đảm khả năng mở rộng dài hạn.


---

---

## PHỤ LỤC ĐỐI CHIẾU & GIẢI QUYẾT MÂU THUẪN BẰNG BẰNG CHỨNG THỰC TẾ

Tuân thủ quy tắc: *"Nếu phát hiện thông tin mâu thuẫn, hãy đối chiếu mã nguồn và bằng chứng thực tế, ghi nhận sự khác biệt trước khi kết luận"*, bảng dưới đây ghi nhận **5 điểm khác biệt/mâu thuẫn** phát hiện xuyên suốt quá trình kiểm toán và kết luận chuẩn hóa cuối cùng:

| Mã Mâu Thuẫn | Nguồn Thông Tin Ban Đầu / Tài Liệu Cũ | Bằng Chứng Mã Nguồn & Thực Thi Trực Tiếp | Kết Luận Chuẩn Hóa Cuối Cùng |
| :---: | :--- | :--- | :--- |
| **DISC-01** | [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md) & [SOFTWARE_AUDIT_REPORT.md](file:///Users/aigen/Downloads/bai_thu-main/SOFTWARE_AUDIT_REPORT.md) (ngày `05/12`) mô tả kiến trúc **1 Frontend Flutter duy nhất** tại cổng `:8083` phục vụ cả khách hàng (`/`, `/customer`) lẫn thu ngân, kèm `32` lỗi lịch sử (`BUG-01..32`). | Kiểm tra [myapp/docker-compose.yml](file:///Users/aigen/Downloads/bai_thu-main/myapp/docker-compose.yml) và cây mã nguồn thực tế xác nhận hệ thống đã nâng cấp sang **2 Frontend độc lập** (`myapp/customer-web` React 19 tại `:8084` + `myapp/frontend` Flutter Web tại `:8083`). Kiểm thử hồi quy 16 nhãn sửa lỗi lịch sử cho thấy **`13/16` lỗi cũ đã được vá thật**, nhưng **`3` bản vá cũ bị thủng/chưa triệt để** (`BUG-31` còn 4 file `.sql` trong `git ls-files`; `BUG-12` còn hardcode `CASHIER` ở `PUT /tables/<id>/status`; `BUG-09` còn commit rời rạc từng đơn trong vòng lặp thanh toán bàn). | Đánh giá trên kiến trúc **4 thành phần thực tế đang chạy** (`:8084`, `:8083`, `:8082`, `:3308`); đưa 3 lỗi tái phát vào danh mục lỗi hiện hành (`BUG-02`, `BUG-06`, `BUG-17`) và ghi nhận `5,005` dòng UI Flutter cũ (`LandingPage`, `CustomerHomePage`) là mã mồ côi (`BUG-41`). |
| **DISC-02** | Ở Giai đoạn 2 (đọc mã tĩnh ban đầu), bảng tóm tắt đầu tệp `FEATURE_MATRIX.md` cộng tổng là `58` dòng và đánh giá tĩnh `F-50` (*Cấu hình cửa hàng*) là `PARTIAL` (chạy được 8 trường gốc), còn `F-09`, `F-20`, `F-21`, `F-24` là `IMPLEMENTED`. | 1. Đếm trực tiếp từng mã định danh từ `F-01` đến `F-53` có chính xác **`53` chức năng** (`48` trong phạm vi + `5` mở rộng POS `F-27..F-31`).<br>2. Chạy kiểm thử HTTP sống ở GĐ 6 & trình duyệt ở GĐ 3, 5, 8, 10 chứng minh: `GET /settings` (`F-50`) sập **`HTTP 500`** (`Instance of 'Blob'`) làm trắng form; `F-21` chặn gọi món lượt 2 trên bàn `OCCUPIED` (`409`) & lưu sai `order_source='POS'`; `F-20` bỏ trống `client_token = NULL` (`403`); `F-24` làm kẹt `RSV-531075` ở `SEATED` sau thanh toán; `F-09` cắt mất nút `Sửa/Xóa` trên `/products` ở `1440px`. | Chuẩn hóa tổng số chức năng chính thức là **`53` chức năng** (`31 COMPLETED` + `22 INCOMPLETE`), hạ cấp `F-09`, `F-20`, `F-21`, `F-24`, `F-50` xuống nhóm **Chưa hoàn thành (`PARTIAL / BROKEN`)** theo đúng bằng chứng runtime. |
| **DISC-03** | Ở Giai đoạn 4 (`ROUTE_INVENTORY.md`), bảng tổng quan ghi Backend có `88` route handlers; trong khi Giai đoạn 6 (`API_INVENTORY.md`) ghi nhận tổng cộng `120` API Endpoints. | Đối chiếu trực tiếp [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart) và [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart): con số `88` ở GĐ 4 gộp các lời gọi hàm `crud()` theo nhóm thực thể, còn khi tách chuẩn từng cặp `(HTTP Method + URI Pattern)` thì `16` thực thể `crud()` sinh chính xác `16 × 4 = 64` endpoints + `42` endpoints tường minh trong `server.dart` + `14` endpoints trong `luxury_module.dart` = **`120` API Endpoints** (`118` REST + `2` WebSocket). | Sử dụng con số chính xác **`120` API Endpoints** (`119` hoạt động, `1` lỗi `HTTP 500` tại `GET /settings`) làm chuẩn đối chiếu toàn cục. |
| **DISC-04** | Bộ kiểm thử Widget tự động [responsive_audit_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/responsive_audit_test.dart) của dự án chạy `flutter test` báo **`6/6` mốc khung nhìn `PASS`** (`0` lỗi `RenderFlex overflow`), ngụ ý giao diện Admin/POS đã tương thích mọi màn hình. | Mở trực tiếp trên trình duyệt Chromium thực tế ở 5 kích thước (`1440px`, `1280px`, `768px`, `390px`, `360px`) tại GĐ 10 phát hiện: `SingleChildScrollView` ngang đã triệt tiêu ngoại lệ `RenderFlex overflow` trong môi trường test giả lập nhưng ngoài thực tế lại **cắt đứt cột `Tồn kho` và giấu cột nút `Sửa/Xóa` ra ngoài mép phải ở `1440×900`**, đồng thời tại `1280×800` Sidebar `272px` ép vùng nội dung POS còn `1008px < 1120px` làm mất cột Hóa đơn song song. | Không chấp nhận kết quả `PASS` hạn chế của Widget Test giả lập; ghi nhận lỗi bố cục thực tế mức **`HIGH` (`BUG-15`)** kèm thông số pixel đo trên trình duyệt thật. |
| **DISC-05** | Nhãn giao diện trên màn hình bán hàng POS [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L1588) hiển thị dòng chữ `"Đồng bộ 5s"` / `"Tự động 5s"`; đồng thời `App.tsx` có khai báo `React.lazy` cho 4 trang con của Customer Web. | Đọc mã nguồn [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L163) xác nhận `Timer.periodic` thực tế đặt `Duration(seconds: 15)` (không phải `5s`). Trên Customer Web, `vite build` ở GĐ 11 xác nhận `React.lazy` có tách 4 chunk trang con khi build mới, nhưng bản build đang chạy trong container cộng với `BrandPreloader.tsx` khóa cứng màn hình `1,550 ms` bằng `setTimeout` làm chậm thời điểm hiển thị thực tế lần đầu. | Ghi nhận chính xác cả hai bằng chứng (`BUG-30` cho `BrandPreloader 1.55s` + tối ưu bundle/fonts và `BUG-40` cho nhãn `"Đồng bộ 5s"` sai lệch với timer `15s`). |
