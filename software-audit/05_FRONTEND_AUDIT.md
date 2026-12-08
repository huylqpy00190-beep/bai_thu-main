# 05_FRONTEND_AUDIT — KIỂM TOÁN CHỨC NĂNG HAI FRONTEND, ÁNH XẠ API & TƯƠNG TÁC UI (GIAI ĐOẠN 5)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 5 (Phân tích 6 lớp thực thi UI → Event → Logic → API → Real Data → Response trên toàn bộ 16 tiêu chí chức năng của React Customer Web `:8084` và Flutter Admin/POS `:8083`).

---

<!-- Nguồn thành phần 1/3: FRONTEND_FUNCTIONAL_AUDIT.md -->

# FRONTEND FUNCTIONAL AUDIT — BÁO CÁO KIỂM TOÁN CHỨC NĂNG HAI FRONTEND (AUDIT GIAI ĐOẠN 5)

- **Ngày kiểm toán:** `2026-12-07`
- **Chế độ kiểm toán:** **Read-Only 100%** (Phân tích trực tiếp mã nguồn React/TypeScript & Flutter/Dart đối chiếu với Backend Shelf API và kiểm tra phản hồi API không biến đổi dữ liệu; không chỉnh sửa mã nguồn hay cơ sở dữ liệu).
- **Đối tượng kiểm toán:**
  1. **APP-01 — Customer Website (`myapp/customer-web` — `http://localhost:8084`):** React `19.3.1` + TypeScript `5.9.3`.
  2. **APP-02 — Admin & POS Dashboard (`myapp/frontend` — `http://localhost:8083`):** Flutter Web `3.50.1` / Dart.

---

## 1. Ma Trận Phân Tầng Mức Độ Hoàn Thiện 6 Lớp (UI → Event → Logic → API → Real Data → Response)

Theo quy tắc kiểm toán (*"Không đánh giá một chức năng là hoàn chỉnh nếu chỉ có giao diện"*), bảng dưới đây bóc tách từng chức năng trên cả 2 Frontend qua **6 lớp thực thi**:

| Mã CN | Chức Năng Frontend | 1. Giao Diện (UI) | 2. Sự Kiện (Event) | 3. Xử Lý Logic | 4. Gọi API | 5. Dữ Liệu Thật | 6. Xử Lý Kết Quả | Kết Luận Hoàn Thiện |
|---|---|:---:|:---:|:---:|:---:|:---:|:---:|---|
| **CW-F01** | Trang chủ: Hiển thị Trạng thái quán, Bàn trống, Giờ vàng, Món nổi bật, Không gian, Đánh giá, Sự kiện, Coupon | ✅ | ✅ | ✅ | ✅ `GET /public/showcase` + WS | ✅ MySQL | ⚠️ Nuốt lỗi mạng thành mặc định | **`PARTIAL`** *(Thiếu UI báo lỗi khi mất kết nối API)* |
| **CW-F02** | Thực đơn: Tìm kiếm, Lọc giá, Lọc Signature, Lọc nhóm cha–con & Hiển thị tồn kho khả dụng | ✅ | ✅ | ✅ | ✅ `GET /public/menu` | ✅ MySQL | ⚠️ Khi API lỗi lại hiện *"Không khớp bộ lọc"* | **`IMPLEMENTED`** *(Lưu ý nhầm Empty/Error state)* |
| **CW-F03** | Chi tiết món ăn (`DishDetailModal`): Khẩu vị (`applicable_notes`), Món kết hợp (`pairings`), Thêm vào giỏ | ✅ | ✅ | ✅ | ✅ `GET /public/products/<id>` | ✅ MySQL | ⚠️ Bỏ qua mảng `gallery` đa ảnh từ API | **`IMPLEMENTED`** *(Chưa render `gallery`)* |
| **CW-F04** | Khay chọn món (`CartContext` + `CartDrawer`): Thêm/Sửa/Xóa món, Tính thuế VAT & Mã giảm giá | ✅ | ✅ | ⚠️ Gộp chung dòng cùng `product_id` dù khác ghi chú | — *(Local)* | ✅ Từ sản phẩm thật | ⚠️ Snapshot giá/kho cũ trong `sessionStorage` không tự cập nhật | **`PARTIAL`** *(Lệch làm mới giá/coupon khi F5)* |
| **CW-F05** | Khách gọi món trực tiếp tại bàn (`CartDrawer` → chế độ `DINE_IN`) | ✅ | ✅ | ⚠️ Chỉ lọc bàn `AVAILABLE` | ✅ `POST /public/orders` | ✅ Ghi vào `orders` | ⚠️ Chặn khách gọi thêm lượt 2 tại bàn đang ngồi (`OCCUPIED`) | **`PARTIAL`** *(Gọi lượt 1 `PASS`, gọi bồi lượt 2 bị khóa)* |
| **CW-F06** | Đặt bàn trực tuyến 3 bước + Đính kèm món đặt trước (`ReservationPage`) | ✅ | ✅ | ✅ | ✅ `GET .../availability`, `POST /public/reservations` | ✅ Ghi vào `reservations` | ⚠️ Giá món đặt trước khi đang Giờ vàng bị lưu về giá gốc | **`IMPLEMENTED`** *(Nhỏ: lệch giá Giờ vàng trên vé đặt trước)* |
| **CW-F07** | Tra cứu & Khách tự hủy lịch đặt bàn (`ReservationPage` tab `LOOKUP`) | ✅ | ✅ | ⚠️ Hủy không hỏi xác nhận & không khóa nút | ✅ `GET/POST /public/reservations/<code>` | ✅ MySQL + WS | ✅ Cập nhật thẻ đặt bàn tức thì | **`IMPLEMENTED`** *(Thiếu confirm & khóa bấm đúp khi hủy)* |
| **CW-F08** | Gửi biểu mẫu Liên hệ & Đặt tiệc VIP (`ContactPage`) | ✅ | ✅ | ✅ | ✅ `POST /public/contacts` | ✅ Ghi `contact_messages` | ✅ Hiện thẻ xác nhận xanh + xóa form | **`IMPLEMENTED` (100%)** |
| **AD-F01** | Đăng nhập nội bộ & Tự động đăng xuất khi `HTTP 401` (`LoginPage`, `Api`) | ✅ | ✅ | ✅ | ✅ `POST /login` | ✅ JWT/Session thật | ⚠️ Đăng xuất chỉ xóa local, chưa hủy token Server | **`IMPLEMENTED`** *(Thiếu gọi API logout Server)* |
| **AD-F02** | Bảng điều khiển Tổng quan (`DashboardPage`): KPI, Biểu đồ `fl_chart`, Top món, Đơn gần đây | ✅ | ✅ | ✅ | ✅ `GET /dashboard/summary`, `/products`, `/tables`, `/reports/orders` | ✅ MySQL | ✅ Có Loading, Empty, Error + Retry | **`IMPLEMENTED` (100%)** |
| **AD-F03** | Bán hàng POS (`SaleLayoutPage`): Chọn bàn, Chọn món, Giỏ nháp theo từng bàn, Lưu đơn, Thu tiền | ✅ | ✅ | ⚠️ `Lưu đơn` rớt mã giảm giá nếu giỏ lẻ < `min_order` dù tổng bàn đủ | ✅ `POST /orders`, `POST /tables/<id>/checkout` | ✅ Khóa dòng `FOR UPDATE` | ✅ Báo đơn mới từ khách qua WS + giải phóng bàn | **`IMPLEMENTED`** *(Có lỗi cạnh khi bấm `Lưu đơn` kèm coupon)* |
| **AD-F04** | Bố trí nút bán nhanh POS (`SaleLayoutPage` chế độ `_layoutEditMode`, 6 trang) | ✅ | ✅ | ⚠️ Không ẩn với `CASHIER` | ✅ `POST/PUT/DELETE /layout`, `PUT /layout/reorder` | ✅ `sale_screen_layout` | ✅ Lưu màu, vị trí, thứ tự thật | **`IMPLEMENTED`** |
| **AD-F05** | Quản lý Đặt bàn Lễ tân (`ReservationsPage`): Lọc, Tạo mới, Duyệt xếp bàn, Nhận khách mở POS | ✅ | ✅ | ⚠️ Form tạo mới không validate; thiếu cờ `busy` chống bấm đúp | ✅ `GET/POST/PUT /reservations`, `POST .../seat` | ✅ MySQL + WS | ⚠️ Hủy lịch 1 chạm không có hộp thoại xác nhận | **`PARTIAL`** *(Thiếu validate form tạo & khóa bấm đúp)* |
| **AD-F06** | Quản trị 14 danh mục CRUD chuẩn (`CrudPage`: Mặt hàng, Nhóm, Thuế, Gia vị, Ghi chú, Giờ vàng, Bàn, Khu vực, Khách, Coupon, PTTT, Thiết bị, Sự kiện, Đánh giá) | ✅ | ✅ | ⚠️ `is_featured` & `is_approved` hiện ô chữ thô thay vì Dropdown `1/0`; `/events` & `/reviews` thiếu `_required` | ✅ `GET/POST/PUT/DELETE /<entity>` + `POST /uploads/image` | ✅ MySQL | ✅ Soft-delete có nhập lý do + đồng bộ WS | **`PARTIAL` → `IMPLEMENTED`** *(12 bảng tốt, 2 bảng mới thiếu dropdown boolean)* |
| **AD-F07** | Quản trị Hộp thư Liên hệ (`/#/contacts` trên `CrudPage`) | ✅ | ✅ | 🔴 Xung đột `_enumValues['status']` của Bàn ăn | ❌ Bị chặn ở `Form.validate()` trước khi gọi `PUT /contacts/<id>` | ✅ Đọc danh sách thật | ❌ Không thể lưu cập nhật trạng thái liên hệ; thừa nút `+ Thêm mới` | **`BROKEN` trên nhánh Sửa (`[UI-BUG-02]`)** |
| **AD-F08** | Quản lý Nhân viên (`EmployeesPage`): Tìm kiếm, Lọc vai trò, Thêm, Sửa, Khóa/Mở khóa | ✅ | ✅ | ⚠️ Chỉ cho chọn cứng 3 vai trò hệ thống | ✅ `GET/POST/PUT /employees` | ✅ `users`, `user_roles` | ✅ Đầy đủ Loading, Confirm, Error trong Dialog | **`IMPLEMENTED`** *(Chưa nạp vai trò tùy chỉnh)* |
| **AD-F09** | Phân quyền theo Vai trò (`RolesPage`) | ✅ | ✅ | ⚠️ Thiếu UI Thêm/Sửa/Xóa vai trò dù Backend có `/roles` | ✅ `GET /permissions`, `PUT /permissions/<r>/<p>` | ✅ `role_permissions` | ⚠️ Nhân viên đang online không nhận quyền mới cho tới khi đăng xuất | **`PARTIAL`** *(Chỉ bật/tắt quyền, chưa quản lý CRUD vai trò & chưa gọi `/me`)* |
| **AD-F10** | Cấu hình Cửa hàng (`StoreSettingsPage`) | ✅ | ✅ | ⚠️ Thiếu ô `tagline` & `opening_hours` | 🔴 `GET /settings` trả `HTTP 500` | ❌ Trống rỗng do lỗi `Blob` | ⚠️ Nếu bấm Lưu đè sẽ có nguy cơ ghi rỗng thông tin quán | **`BROKEN` khi tải (`[UI-BUG-01]`)** |
| **AD-F11** | Sao lưu & Khôi phục dữ liệu (`BackupPage`) | ✅ | ✅ | ✅ | ✅ `GET/POST /backups`, `POST /backups/restore` | ✅ File `.sql` thật | ✅ Có hộp thoại cảnh báo nguy hiểm + khóa `busy` | **`IMPLEMENTED` (100%)** |
| **AD-F12** | Thùng rác Lý do xóa/trả (`VoidReasonsPage`): Khôi phục & Kiểm tra liên kết trước khi xóa vĩnh viễn | ✅ | ✅ | ⚠️ Bộ lọc phân hệ thiếu `events`, `reviews`, `contacts` | ✅ `GET /void-reasons`, `POST .../restore`, `GET .../relations`, `DELETE ...` | ✅ `deleted_records` | ✅ Khóa từng dòng theo `_busyTrashId` | **`IMPLEMENTED`** |
| **AD-F13** | Quản lý Ca làm việc Thu ngân (`Work Sessions`) | ❌ Không có UI | ❌ | ❌ | ❌ Không gọi `/sessions/*` | — | — | **`NOT IMPLEMENTED` trên Frontend** *(Dù Backend đã có 3 API)* |

---

## 2. Kiểm Toán Chi Tiết Theo 16 Tiêu Chí Chức Năng Bắt Buộc

### 1. Kiểm tra tất cả Button
- **Customer Website:** Mọi nút CTA, nút lọc, nút tăng giảm số lượng và nút gửi form đều gắn hàm xử lý thật; khóa `disabled` khi hết hàng (`outOfStock`) hoặc đang gửi (`submitting`).
  - *Thiếu sót:* Nút `"Hủy lịch hẹn này"` ([ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L364-L371)) không có cờ `disabled` khi đang gọi API hủy và không bật hộp thoại xác nhận trước khi hủy.
- **Admin Dashboard:** Hầu hết các nút chuẩn (`AppPrimaryButton`, `FilledButton`) có khóa trạng thái `loading`/`saving`/`busy`.
  - *Thiếu sót:* (1) Nút `"← Trang chủ"` trên `LoginPage` tự vòng lại `/login`; (2) Nút `"+ Thêm mới"` hiển thị sai nghiệp vụ trên `/contacts`; (3) 4 nút hành động trên `ReservationsPage` (*Đặt bàn mới, Duyệt & Xếp bàn, Nhận khách → Mở POS, Hủy lịch / Hoàn tất*) không có biến khóa khi đang gửi request và nút *Hủy lịch* không hỏi xác nhận; (4) Các nút Ghi trên `StoreSettingsPage`, `ReservationsPage` và chế độ `Bố trí nút bán` trên `SaleLayoutPage` chưa ẩn theo quyền RBAC phía client.

### 2. Kiểm tra tất cả Form
- Tổng cộng đã rà soát **4 biểu mẫu khách hàng** trên `:8084` và **11 loại biểu mẫu / hộp thoại nhập liệu** trên `:8083` (bao gồm `CrudPage` phục vụ 15 bảng có cột `editable`).
- **Phát hiện nghiêm trọng trên Form:**
  1. **Form Cấu hình cửa hàng (`/#/store-settings`):** Bị rỗng dữ liệu đầu vào do lỗi `HTTP 500` từ `GET /settings`; nếu quản trị viên gõ tên mới rồi bấm *Lưu thay đổi*, các ô đang trống (*Địa chỉ, SĐT, Email*) sẽ bị gửi chuỗi rỗng `""` ghi đè lên cấu hình đang chạy của nhà hàng!
  2. **Form Sửa Hộp thư liên hệ (`/#/contacts`):** Bị kẹt hoàn toàn không thể bấm Lưu do lỗi kiểm tra enum `status`.
  3. **Form Tạo lịch đặt bàn nội bộ (`ReservationsPage._showCreateDialog`, `#L338-L462`):** Dùng `TextField` rời thay vì `Form` + `TextFormField`, đóng hộp thoại ngay lập tức khi bấm `"Lưu lịch đặt"` trước khi biết API thành công hay thất bại (nếu nhập sai giờ hoặc thiếu SĐT, toàn bộ dữ liệu vừa gõ bị mất trắng).
  4. **Form Sửa Mặt hàng (`/products`) & Đánh giá (`/reviews`):** Hai cột boolean mới `is_featured` (*Món nổi bật*) và `is_approved` (*Duyệt hiển thị*) chưa được khai báo trong `_choiceOptionsFor` ([crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L662-L672)), nên bị kết xuất thành **ô nhập văn bản tự do** thay vì Dropdown chọn `Có / Không`.

### 3. Kiểm tra Validation (Kiểm tra tính hợp lệ dữ liệu)
- **Điểm mạnh:** Kiểm tra chặt chẽ email regex, ngày bắt đầu ≤ ngày kết thúc (`coupons`), giờ bắt đầu ≠ giờ kết thúc (`happy_hours`), chống chọn nhóm con làm nhóm cha quá 2 cấp (`categories`), khóa số âm và số thập phân cho ID/số ghế (`_numeric`).
- **Bất đồng bộ Validation giữa Frontend & Backend (`[FE-BUG-04]`):**
  - **Độ dài SĐT:** Customer Website và API Public cho phép `8–20` ký tự, nhưng Admin `CrudPage` / `EmployeesPage` / `StoreSettingsPage` chỉ cho phép `8–15` chữ số (nếu khách quốc tế đặt bàn với SĐT 16 số, sau đó Admin mở `/customers` sửa tên khách đó sẽ bị chặn bởi bộ lọc 15 số của Admin!).
  - **Thiếu `_required` phía Client cho `/events` và `/reviews`:** Trong `crud_page.dart#L61-L82`, bản đồ `_required` chưa khai báo trường bắt buộc cho `/events` (`title`) và `/reviews` (`author_name`, `content`, `rating`), cũng như chưa đưa `rating` (1–5 sao) vào `_numeric`.
  - **Số lượng khách đặt bàn:** Customer Website cho chọn `[1, 2, 3, 4, 5, 6, 8, 10, 12]` (Backend nhận `1..30`), nhưng hộp thoại tạo lịch trên Admin `ReservationsPage#L407` chỉ cho chọn số chẵn `[2, 4, 6, 8, 10, 12]` (không tạo được bàn 1 khách, 3 khách hoặc 5 khách!).

### 4. Kiểm tra State Management (Quản lý trạng thái)
- **Customer Website (`StoreContext`, `CartContext`, `ToastContext`):**
  - Kiến trúc Context gọn nhẹ, lắng nghe WebSocket `/api/public/ws` tự động tải lại thực đơn, bàn trống và trạng thái phiếu đặt bàn.
  - **Lỗi React 19 Batching trong `CartContext.addItem` (`[FE-BUG-03]`):** Hàm `addItem` ([CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx#L87-L126)) gán biến cục bộ `let added = false` bên trong callback bất đồng bộ `setItems((prev) => { added = true; ... })` rồi trả về `return added;` ngay bên ngoài. Trong cơ chế gom nhóm cập nhật (Automatic Batching) của React 19, khi có nhiều cập nhật state liên tiếp, callback `setItems` chưa chạy ngay lập tức khiến `addItem` trả về `false` sai lệch (báo lỗi *"Món đã hết phần"* giả dù món vẫn được thêm!).
- **Admin Dashboard (`AuthStore`, `RealtimeSync`, `StatefulWidget`):**
  - `RealtimeSync` quản lý bộ đếm `_listenerCount` thông minh, tự đóng WebSocket khi không còn trang nào lắng nghe và tự kết nối lại sau `4s` nếu rớt mạng.
  - **Lỗ hổng đồng bộ quyền (`[FE-BUG-07]`):** Quyền của nhân viên (`permissions`) chỉ lưu một lần vào `SharedPreferences` lúc đăng nhập (`LoginPage#L70`). Toàn bộ ứng dụng **không bao giờ gọi `GET /me`**, nên khi Admin thay đổi quyền trên `/#/roles`, phiên làm việc của Quản lý/Thu ngân đang mở không được cập nhật.

### 5. Kiểm tra Dữ liệu Hiển thị
- Định dạng tiền tệ VNĐ (`formatCurrency` / `formatMoney`), ngày giờ địa phương (`toLocal()`), phả hệ nhóm món `"Nhóm cha › Nhóm con"` và tồn kho khả dụng (`available_stock` trừ đi các đơn đang mở) hiển thị chính xác.
- **Các điểm lệch hiển thị:**
  1. `DishDetailModal.tsx` nhận trường `gallery` từ `GET /api/public/products/<id>` nhưng không hiển thị bộ sưu tập ảnh phụ.
  2. Trên bảng `/products` và `/reviews` của Admin, cột `is_featured` và `is_approved` hiển thị số thô `1` / `0` thay vì huy hiệu trạng thái (`AppStatusChip`).
  3. Nhãn trạng thái đồng bộ trên `SaleLayoutPage` (`#L1588`, `#L1779`) ghi chữ `"Đồng bộ 5s"` / `"Tự động 5s"`, trong khi `Timer.periodic` thực tế ở dòng `163` chạy mỗi **`15 giây`** (`Duration(seconds: 15)`).

### 6. Kiểm tra Loading State
- **Tốt:** Customer Website có `BrandPreloader`, `Suspense` spinner khi chuyển chunk, `skeleton` 6 ô trên `/menu` và 3 khối trong `DishDetailModal`, nhãn `"Đang kiểm tra bàn trống..."` trên `/reservation`. Admin Dashboard có `AppLoading`, `LinearProgressIndicator` khi làm mới ngầm mà không giật mất dữ liệu cũ (`if (loading && d != null)` trên `DashboardPage`), và `RefreshIndicator` kéo để tải lại.

### 7. Kiểm tra Empty State
- **Tốt:** Cả hai Frontend đều có giao diện Empty State chỉn chu cho giỏ hàng rỗng, danh sách lọc rỗng (kèm nút `"Đặt Lại Bộ Lọc"` / `"Xóa bộ lọc"`), bàn chưa gọi món, biểu đồ chưa có doanh thu, thùng rác trống.

### 8. Kiểm tra Error State
- **Admin Dashboard:** Hầu hết các trang dùng `AppErrorState` có nút `"Thử lại"` rõ ràng; các hộp thoại `FormDialogShell` hiển thị khung báo lỗi đỏ ngay bên trong modal mà không làm mất dữ liệu đang nhập. *(Ngoại lệ: `ReservationsPage#L664` chỉ hiện dòng chữ trần `Text('Lỗi: $_error')` không có nút Thử lại).*
- **Customer Website — Lỗi nuốt trạng thái lỗi mạng (`[FE-BUG-01]`):** `StoreContext` có biến `error` (`StoreContext.tsx#L87`, `#L120`), nhưng **không một trang nào (`HomePage`, `MenuPage`, `ReservationPage`, `AboutPage`, `ContactPage`) đọc biến `error` này để hiển thị!** Hệ quả là khi mất kết nối Backend, trang `/menu` hiển thị nhầm thông báo *"Không tìm thấy món ăn phù hợp bộ lọc"*, còn `ReservationPage.loadAvailability` (`#L110`) bỏ trống khối `catch {}` làm lưới khung giờ biến mất không lời giải thích.

### 9. Kiểm tra Thông báo Thành công (Toast & SnackBar)
- **Customer Website (`ToastContext.tsx`):** Hàng đợi tối đa 4 thông báo góc dưới phải, tự đóng sau `4.8s`, có nút `X` đóng tay, không che khuất `MobileBottomDock` (`bottom: clamp(5.2rem, 4vw, 2rem)`).
- **Admin Dashboard (`SnackBar`):** Các trang viết mới dùng `..hideCurrentSnackBar()..showSnackBar(...)` tránh xếp chồng thông báo; tuy nhiên `ReservationsPage` (`#L237`, `#L306`) và `SaleLayoutPage._notify` (`#L1339`) gọi thẳng `showSnackBar` không kèm `hideCurrentSnackBar()`, khiến bấm nhiều lần sẽ xếp hàng đợi `SnackBar` kéo dài nhiều giây và tràn sang trang khác khi chuyển route.

### 10. Kiểm tra Xử lý Lỗi API
- Cả `requestJson` (`api.ts`) và `Api._send` (`api.dart`) đều bắt lỗi JSON hỏng, trích xuất thông báo tiếng Việt từ trường `data['error']` của Backend; riêng `Api` trong Flutter có `timeout(15s)` tường minh và tự xóa phiên khi gặp `401`.
- *Điểm yếu phía React (`api.ts#L80`):* Hàm `fetch` không gắn `AbortController` timeout — nếu mạng treo lơ lửng, nút Submit sẽ quay vòng vô hạn.

### 11. Kiểm tra Giỏ hàng (Customer Tasting Tray & Admin POS Draft)
- **Phát hiện 1 — Chặn khách gọi thêm món lượt 2 tại bàn đang ngồi (`[FE-BUG-02]`):** Sau khi khách tại bàn `T1` gửi đơn đầu tiên thành công (`POST /api/public/orders`), bàn `T1` chuyển sang trạng thái `OCCUPIED`. Khi khách muốn gọi thêm món tráng miệng (lượt 2), `CartDrawer.tsx#L71` lọc `tables.filter(t => t.status === 'AVAILABLE')` làm **bàn `T1` biến mất khỏi danh sách chọn**, đồng thời Backend `POST /public/orders` (`server.dart#L5574`) cũng từ chối bàn `OCCUPIED` với lỗi `409` (*"Bàn này đang có khách ngồi, vui lòng chọn bàn trống khác"*). Khách cũng không thể tự gọi món tại bàn `RESERVED` vừa được Lễ tân giữ chỗ cho mình!
- **Phát hiện 2 — Gộp chung dòng món có ghi chú khẩu vị khác nhau:** Cả `CartContext` (`CartContext.tsx#L93`) lẫn `_posCart` trên POS (`sale_layout_page.dart#L618`) đều dùng `product_id` làm khóa duy nhất. Nếu 1 bàn gọi 2 phần bò Wagyu với 2 độ chín khác nhau (*1 phần Medium Rare, 1 phần Well Done*), hệ thống gộp thành 1 dòng `2x Wagyu` (trên Customer Web nối chuỗi ghi chú; trên POS ghi đè thành 1 ghi chú chung).
- **Phát hiện 3 — Nút `Lưu đơn` trên POS bỏ sót mã giảm giá khi bàn đã có đơn mở (`[FE-BUG-05]`):** Tại `sale_layout_page.dart#L697-L700`, điều kiện `canApplyOnNewCart` so sánh `_cartSubtotal >= minOrder` thay vì `_discountEligibleGross >= minOrder`. Nếu bàn đã có đơn `600.000đ`, gọi thêm món `250.000đ` và chọn mã giảm giá đơn tối thiểu `800.000đ`, khung hóa đơn báo đã giảm giá nhưng khi bấm **`Lưu đơn`** thì mã giảm giá không được gửi lên Backend!
- **Phát hiện 4 — Lệch hiển thị ưu đãi khi Đặt bàn kèm món trước:** `CartDrawer` cho phép chọn mã giảm giá ở cả chế độ `Đặt trước kèm bàn`, nhưng API `POST /public/reservations` không áp dụng coupon và lưu `unit_price` theo giá gốc chưa trừ Giờ vàng (`luxury_module.dart#L1312`).

### 12. Kiểm tra Tìm kiếm và Lọc
- **Phân biệt dấu tiếng Việt (Diacritic-sensitive):** Tất cả ô tìm kiếm trên cả 2 Frontend (`MenuPage`, `CrudPage`, `SaleLayoutPage`, `EmployeesPage`, `RolesPage`, `VoidReasonsPage`) đều dùng `.toLowerCase().includes(q)` mà chưa bỏ dấu tiếng Việt (gõ `"bo wagyu"` hoặc `"tom hum"` không dấu sẽ trả về `0` kết quả).
- **Hành vi tìm kiếm không đồng nhất trên Admin (`[FE-BUG-08]`):** Mọi trang khác lọc tức thì ngay khi gõ phím (`onChanged`), riêng `ReservationsPage#L614` chỉ lọc khi nhấn phím **`Enter`** (`onSubmitted`) và không có nút `X` xóa nhanh từ khóa. Ngoài ra trên `CrudPage#L1873`, nhấn `Enter` gọi lại `load()` nhưng không truyền `?q=` lên API mà chỉ tải lại tối đa 500 dòng.

### 13. Kiểm tra Phân trang
- `CrudPage` và `VoidReasonsPage` phân trang client-side chuẩn (`15` dòng/trang), tự reset về trang 1 khi lọc.
- **Giới hạn ngầm 500 bản ghi (`[FE-BUG-09]`):** Vì `CrudPage` không truyền `?page=&limit=` lên Backend mà dựa vào `LIMIT 500` mặc định của `server.dart#L1484`, khi nhà hàng vượt quá `500` đơn hàng/khách hàng/thanh toán trong kỳ, các bản ghi từ thứ `501` trở đi không bao giờ xuất hiện trên bảng phân trang Frontend.
- Các trang `ReservationsPage`, `EmployeesPage`, `BackupPage` chưa có phân trang.

### 14. Kiểm tra Dữ liệu bị Trùng
- **Chống trùng tốt ở tầng Backend + DB:** Trùng mã món, tên nhóm, tên bàn, mã coupon, email nhân viên đều trả thông báo tiếng Việt rõ ràng (`409` nhắc kiểm tra mục *Lý do xóa/trả*).
- **Cho phép trùng ở UI:**
  1. Trong chế độ *Bố trí nút bán nhanh* trên POS (`SaleLayoutPage.addProductToLayout`, `#L1117-L1258`), thu ngân/quản lý có thể thêm **cùng một món ăn nhiều lần vào cùng Trang 1** mà UI và Backend không chặn trùng `product_id`.
  2. Khách hàng bấm gửi form Đặt bàn hoặc Liên hệ nhiều lần liên tiếp (sau khi lần trước đã xong) có thể tạo nhiều bản ghi trùng thông tin cho tới khi chạm ngưỡng Rate-limit (`15` lần/phút).

### 15. Kiểm tra Thao tác Nhiều lần (Double-Click / Idempotency)
- Các form chính (`CartDrawer`, `ReservationPage` đặt bàn, `ContactPage`, `LoginPage`, `_CrudEditorDialog`, `_AddEmployeeDialog`, `BackupPage`, `SaleLayoutPage` lưu/thanh toán) đều khóa nút bằng cờ `submitting`/`saving`/`busy`.
- **Điểm hở chống bấm đúp (`[FE-BUG-06]`):** `ReservationsPage` (`_seatGuestToPos`, `_showAssignAndConfirmDialog`, `_updateStatus`, `_showCreateDialog`) và nút `"Hủy lịch hẹn này"` trên `ReservationPage.tsx` **không có cờ khóa khi đang gọi mạng**. Bấm đúp vào `"Nhận khách → Mở POS"` sẽ bắn 2 request `POST /reservations/<id>/seat` song song, trong đó request thứ 2 đụng bàn vừa chuyển `OCCUPIED` và bật thông báo lỗi đỏ đè lên thông báo thành công!

### 16. Kiểm tra Khả năng Duy trì Trạng thái khi Tải lại Trang (`F5` Reload)
- **Trên Customer Website (`:8084`):**
  - ✅ **Được giữ lại qua `sessionStorage`:** Danh sách món trong giỏ (`lame_cart_v1`), mã khách `client_token`, mã đơn `activeOrderCode`, mã đặt bàn `activeReservationCode`, trạng thái đã xem `BrandPreloader`.
  - ⚠️ **Bị mất hoặc lệch khi `F5` (`[FE-BUG-10]`):**
    1. `selectedCouponCode` không lưu vào `sessionStorage` → tải lại trang mất mã ưu đãi vừa áp dụng.
    2. Giá món và tồn kho lưu cứng trong `lame_cart_v1` không được đồng bộ lại với dữ liệu mới từ `StoreContext.products` sau khi tải lại trang.
    3. Toàn bộ bộ lọc trên `/menu` (từ khóa, khoảng giá, danh mục, Signature) và tab đang mở (`LOOKUP` trên `/reservation`) lưu trong `useState` nên mất sạch khi `F5`.
- **Trên Admin & POS Dashboard (`:8083`):**
  - ✅ **Được giữ lại:** Phiên đăng nhập (`token`, `name`, `role`, `permissions` trong `SharedPreferences`/`localStorage`) và đường dẫn trang hiện tại nhờ Hash URL `/#/...` của `GoRouter`.
  - ⚠️ **Bị mất khi `F5`:** Toàn bộ **giỏ món nháp chưa lưu (`_draftsByTable`)**, ghi chú nháp và mã giảm giá đang chọn trên màn hình POS (`SaleLayoutPage#L109`) chỉ nằm trong RAM nên bấm `F5` sẽ mất trắng các món thu ngân vừa bấm chọn mà chưa ấn `"Lưu đơn"`.


---

<!-- Nguồn thành phần 2/3: FRONTEND_API_MAPPING.md -->

# FRONTEND ↔ BACKEND API MAPPING — ĐỐI CHIẾU HỢP ĐỒNG API TOÀN HỆ THỐNG (AUDIT GIAI ĐOẠN 5)

Tài liệu này ánh xạ chi tiết toàn bộ giao tiếp REST API và WebSocket giữa **Customer Website (`:8084`)**, **Admin & POS Dashboard (`:8083`)** và **Shared Backend (`:8082`)**, chỉ rõ nơi gọi, payload gửi đi, dữ liệu nhận về, cách xử lý lỗi và các điểm lệch hợp đồng (Contract Mismatches).

---

## 1. Bảng Đối Chiếu API Trên APP-01: Customer Website (`myapp/customer-web`)

Tầng dịch vụ tập trung tại [api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts) (tự động đính kèm header `X-Client-Token` từ `sessionStorage`):

| Hàm Frontend (`ApiService`) | Nơi Gọi Trên UI | Phương Thức & Endpoint Backend | Nguồn Xử Lý Backend | Payload / Query Gửi Lên | Dữ Liệu Nhận Về & Xử Lý Tại UI | Đánh Giá Khớp Hợp Đồng |
|---|---|---|---|---|---|---|
| `getShowcase()` | `StoreContext.refreshAll` & WS `TABLES_UPDATED` | `GET /api/public/showcase` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L917) | Không | `{ store, areas, featured_products, reviews, events, coupons, active_happy_hour }` → cập nhật `StoreContext` | ✅ **Khớp 100%** *(lưu ý UI chưa đọc biến `error`)* |
| `getMenu(params)` | `StoreContext.refreshAll` *(không truyền params)* | `GET /api/public/menu` | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5100) | Hỗ trợ `?category_id=&q=&min_price=&max_price=&featured=1` *(UI hiện tải 1 lần rồi lọc trên RAM)* | `{ categories, products, spices, item_notes, coupons, active_happy_hour }` *(UI bỏ qua trường `spices` và `today_happy_hours`)* | ✅ **Khớp** *(Trường `stock_quantity` đã trừ đơn đang mở)* |
| `getProductDetail(id)` | `DishDetailModal` (`useEffect` theo `activeDishId`) | `GET /api/public/products/<id>` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1054) | `<id>` số nguyên | Sản phẩm + `{ gallery, applicable_notes, pairings }` → hiển thị modal, có skeleton & khung báo lỗi riêng | ⚠️ **Dư trường chưa dùng:** UI chưa hiển thị mảng `gallery` |
| `getTables()` | `StoreContext.refreshAll`, `refreshTables`, `CartDrawer` | `GET /api/public/tables` | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5241) | Không | `{ areas, tables }` → nạp danh sách bàn trống vào `CartDrawer` | ✅ **Khớp 100%** |
| `getReservationAvailability()` | `ReservationPage.loadAvailability` | `GET /api/public/reservations/availability` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1171) | `?date=YYYY-MM-DD&party_size=N&area_id=M` | `{ slots, areas }` → vẽ 14 nút khung giờ, tự chọn khung giờ trống đầu tiên | ⚠️ Khối `catch` rỗng che giấu lỗi mạng |
| `createReservation(payload)` | `ReservationPage.handleSubmit` | `POST /api/public/reservations` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1199) | `{ guest_name, guest_phone, guest_email, reservation_date, reservation_time, party_size, area_id, occasion, dietary_notes, special_requests, items, client_token }` | `{ reservation_code, reservation }` (`HTTP 201`) → hiện thẻ `TicketPass`, lưu `activeReservationCode`, xóa giỏ nếu có đính kèm món | ⚠️ **Lệch giá Giờ vàng:** Backend lưu `unit_price` theo giá gốc chưa giảm Giờ vàng |
| `lookupReservation(code, phone)` | `ReservationPage.handleLookup` & tự làm mới qua WS | `GET /api/public/reservations/<code>` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1456) | `?client_token=...&phone=...` | Bản ghi `ReservationRecord` (`HTTP 200`) hoặc lỗi `403`/`404` → bật Toast đỏ nếu sai mã/SĐT | ✅ **Khớp 100%** |
| `cancelReservation(code, phone)` | `ReservationPage.handleCancelReservation` | `POST /api/public/reservations/<code>/cancel` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1504) | `{ client_token, phone }` | `{ message, reservation }` → cập nhật trạng thái thẻ sang `CANCELLED` | ✅ **Khớp hợp đồng** *(UI thiếu confirm & cờ khóa nút)* |
| `createOrder(payload)` | `CartDrawer.handleSubmitDineInOrder` | `POST /api/public/orders` | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5275) | `{ table_id, order_type: 'DINE_IN', customer_name, customer_phone, note, coupon_code, items, client_token }` | `{ order_code, order }` (`HTTP 201`) → lưu `activeOrderCode`, hiện hộp `trackedOrder`, xóa giỏ | ⚠️ **Xung đột nghiệp vụ lượt 2:** Bàn sang `OCCUPIED` khiến khách không thể gọi thêm món lượt 2 |
| `lookupOrder(code)` | `CartDrawer` (khi mở giỏ có `activeOrderCode`) | `GET /api/public/orders/<id>` | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5773) | `?client_token=...` | `PublicOrderRecord` → cập nhật trạng thái đơn đang phục vụ | ✅ **Khớp 100%** |
| `sendContact(payload)` | `ContactPage.handleSubmit` | `POST /api/public/contacts` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1579) | `{ full_name, phone, email, subject, message }` | `{ id, message }` (`HTTP 201`) → hiện khung xác nhận xanh | ✅ **Khớp 100%** |
| `connectPublicWebSocket()` | `StoreContext` (`useEffect` gốc) | `WS /api/public/ws` | [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L914) | Kết nối WebSocket không cần token | Lắng nghe `MENU_UPDATED`, `STORE_UPDATED`, `TABLES_UPDATED`, `RESERVATION_STATUS_CHANGED`, `RESERVATION_CREATED`; tự nối lại sau `4.5s` | ✅ **Khớp 100%** |

---

## 2. Bảng Đối Chiếu API Trên APP-02: Admin & POS Dashboard (`myapp/frontend`)

Tầng giao tiếp tập trung tại [api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart) (đính kèm `Authorization: Bearer <token>`, timeout `15s`) và [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart):

| Nhóm Nghiệp Vụ | Trang / Widget Gọi | Phương Thức & Endpoint | Nguồn Xử Lý Backend | Hợp Đồng Payload & Kết Quả Thực Tế | Trạng Thái Đối Chiếu |
|---|---|---|---|---|---|
| **Xác thực & Cổng vào** | `LoginPage` | `GET /public/store`, `POST /login` | `server.dart#L5038`, `#L2424` | Tải tên nhà hàng lên banner đăng nhập; gửi `{ email, password }` nhận `{ token, role, name, permissions }` | ✅ **Khớp 100%** |
| **Đăng ký tự do (Đã khóa)** | `LoginPage(registerMode: true)` *(Unreachable)* | `POST /register` | `server.dart#L2335` | Route `/register` trên UI đã bị redirect về `/login`, trong khi endpoint `POST /register` trên Backend vẫn mở nếu gọi trực tiếp API | ⚠️ **Lệch chính sách UI vs API** |
| **Tổng quan & Báo cáo** | `DashboardPage`, `CrudPage` (`/orders`, `/payments`, `/range`, `/monthly`) | `GET /dashboard/summary?from=&to=`, `GET /reports/orders`, `GET /reports/payments`, `GET /reports/range`, `GET /reports/monthly?year=` | `server.dart#L4877-L5035` | Khớp toàn bộ tham số `from`, `to`, `year` và cấu trúc mảng/tổng hợp trả về | ✅ **Khớp 100%** |
| **Bán hàng POS & Thu tiền** | `SaleLayoutPage` | `POST /orders`, `POST /tables/<id>/checkout`, `PUT /tables/<id>/status`, `GET /public/orders/<code>` | `server.dart#L2525`, `#L3030`, `#L3475`, `#L5773` | Tự gộp món mới vào đơn `OPEN` của bàn, kiểm tra khóa kho `FOR UPDATE`, thanh toán toàn bộ đơn mở tại bàn và giải phóng bàn về `AVAILABLE` | ⚠️ `Lưu đơn` (`#L699`) kiểm tra thiếu `_discountEligibleGross` làm rớt `coupon_code` |
| **Bố trí nút nhanh POS** | `SaleLayoutPage` (`_layoutEditMode`) | `GET/POST/PUT/DELETE /layout`, `PUT /layout/reorder` | `server.dart#L3308`, `#L3367` | Lưu `product_id`, `page_no` (`1..6`), `position`, `color` | ✅ **Khớp 100%** |
| **Quản lý Đặt bàn** | `ReservationsPage` | `GET/POST /reservations`, `PUT /reservations/<id>`, `POST /reservations/<id>/seat` | `luxury_module.dart#L1654-L2195` | Lọc theo `status`, `date`, `q`; duyệt gán bàn; chuyển khách vào bàn tạo đơn `POS-RSV-...` và bắn WS sang cả hai Frontend | ⚠️ Thiếu khóa chống bấm đúp khi gọi `POST .../seat` |
| **14 Danh mục CRUD chuẩn** | `CrudPage` | `GET/POST /<path>`, `PUT/DELETE /<path>/<id>` | Hàm `crud()` tại `server.dart#L1458` & `luxury_module.dart#L2198` | Hỗ trợ xóa mềm kèm `{ reason }` đẩy sang `deleted_records`. *Lưu ý: `CrudPage` không truyền `?page=` hay `?q=` lên `GET /<path>` mà tải tối đa `500` dòng mặc định* | ⚠️ `is_featured` & `is_approved` chưa chuẩn hóa `0/1` ở UI |
| **Hộp thư Liên hệ** | `CrudPage` (`/contacts`) | `GET /contacts`, `PUT /contacts/<id>`, `DELETE /contacts/<id>` | `luxury_module.dart#L2198` | `GET` và `DELETE` khớp; **`PUT /contacts/<id>` không bao giờ gọi được từ UI** vì `_CrudEditorDialog` chặn bởi enum `status` của bàn ăn | 🔴 **Hỏng nhánh `PUT` từ UI (`[UI-BUG-02]`)** |
| **Tải ảnh món ăn lên Server** | `_ProductImagePickerField` (`CrudPage`) | `POST /uploads/image` → trả URL `/public/uploads/<name>` | `server.dart#L5815`, `#L5859` | Gửi `{ filename, data_base64 }`, nhận `{ url }` và hiển thị qua `/api/public/uploads/<name>` | ✅ **Khớp 100%** |
| **Nhân sự & Phân quyền** | `EmployeesPage`, `RolesPage` | `GET/POST /employees`, `PUT /employees/<id>`, `GET /permissions`, `PUT /permissions/<roleId>/<permId>` | `server.dart#L4357-L4753` | Thêm/sửa/khóa nhân viên; bật/tắt từng quyền của vai trò | ⚠️ Không gọi `/roles` CRUD & không gọi `/me` |
| **Cấu hình Cửa hàng** | `StoreSettingsPage` | `GET /settings`, `PUT /settings` | `server.dart#L4567`, `#L4586` | 🔴 **`GET /settings` trả `HTTP 500`** do lỗi serialize `Blob` trên cột `TEXT` (`tagline`, `opening_hours`) | 🔴 **Hỏng `GET /settings` (`[UI-BUG-01]`)** |
| **Sao lưu & Thùng rác** | `BackupPage`, `VoidReasonsPage` | `GET/POST /backups`, `POST /backups/restore`, `GET /void-reasons`, `GET /void-reasons/<id>/relations`, `POST /void-reasons/<id>/restore`, `DELETE /void-reasons/<id>` | `server.dart#L3855-L4195`, `#L4755-L4875` | Khớp đầy đủ luồng tạo file `.sql`, khôi phục, hoàn tác bản ghi xóa mềm và kiểm tra khóa ngoại trước khi xóa cứng | ✅ **Khớp 100%** |
| **Đồng bộ Realtime nội bộ** | `RealtimeSync` (`SaleLayout`, `Reservations`, `Crud`, `VoidReasons`) | `WS /api/ws?token=<jwt>` | `server.dart#L2216` | Lắng nghe `NEW_ORDER`, `NEW_RESERVATION`, `RESERVATION_UPDATED`, `DATA_CHANGED`, `REFRESH` | ✅ **Khớp 100%** |

---

## 3. Danh Mục Hàm API Dư Thừa Ở Frontend & Endpoint Bỏ Trống Ở Backend

### 3.1. Các hàm trong `myapp/frontend/lib/core/api.dart` không còn trang hoạt động nào gọi
1. `Api.checkoutOrder` ([api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart#L183-L197)) — **`0` nơi gọi** trong toàn bộ `lib/` (POS hiện thanh toán cấp bàn bằng `Api.checkoutTable` → `POST /tables/<id>/checkout`, làm endpoint `POST /orders/<id>/checkout` ở `server.dart#L2980` cũng không được gọi từ UI).
2. `Api.getPublicMenu`, `Api.getPublicTables`, `Api.createPublicOrder`, `Api.getPublicOrder` (`api.dart#L242-L333`) — Chỉ còn được tham chiếu bởi 2 file trang mồ côi đã ngắt route (`landing_page.dart`, `customer_home_page.dart`).

### 3.2. Các Endpoint đã lập trình trên Shared Backend nhưng KHÔNG có bất kỳ Frontend nào gọi tới
1. `GET /me` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2504)) — Dùng để lấy lại thông tin & quyền mới nhất của nhân viên đang đăng nhập (`0` lượt gọi từ Frontend).
2. `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2228-L2263)) — Bộ 3 API quản lý mở/đóng ca tiền mặt thu ngân (`0` lượt gọi từ Frontend).
3. `GET /roles`, `POST /roles`, `PUT /roles/<id>`, `DELETE /roles/<id>` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4224-L4355)) — Bộ 4 API quản lý danh sách vai trò tùy chỉnh (`RolesPage` chỉ đọc danh sách vai trò gián tiếp qua `GET /permissions` và không gọi 4 endpoint này).
4. `GET /public/reviews` và `GET /public/events` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1148-L1169)) — Hai endpoint lẻ không được gọi riêng vì Customer Website đã gộp tải chung trong `GET /public/showcase`.


---

<!-- Nguồn thành phần 3/3: UI_INTERACTION_TESTS.md -->

# UI INTERACTION TESTS — BẢNG KỊCH BẢN KIỂM THỬ TƯƠNG TÁC & BIÊN CHỨC NĂNG (AUDIT GIAI ĐOẠN 5)

Tài liệu này ghi nhận **36 kịch bản kiểm thử tương tác (Interaction & Edge-Case Test Cases)** trên cả hai Frontend (`APP-01: Customer Website :8084` và `APP-02: Admin & POS Dashboard :8083`), tuân thủ nghiêm ngặt quy tắc kiểm toán:
- Mọi kết luận `PASS` / `FAIL` / `PARTIAL` đều có bằng chứng mã nguồn trực tiếp, kết quả chạy bộ kiểm thử tự động hoặc kiểm tra giao diện/API thực tế ở chế độ Read-Only.
- Các thao tác ghi dữ liệu trực tiếp trên phiên trình duyệt hiện hành không được bấm ghi đè vào MySQL đang chạy theo Quy tắc 5, mà được đối chiếu qua mã nguồn + kết quả chạy thực tế từ các bài test tích hợp (`e2e_luxury_sync_test.dart`, `p0_critical_test.dart`, `widget_test.dart`, `responsive_audit_test.dart`).

---

## 1. Kịch Bản Kiểm Thử Trên APP-01: Customer Website (`http://localhost:8084`)

| Mã Test | Nhóm Kiểm Thử | Kịch Bản Thao Tác & Điều Kiện Biên | Kết Quả Mong Đợi | Kết Quả Thực Tế & Bằng Chứng | Đánh Giá |
|---|---|---|---|---|---:|
| **CW-IT01** | Loading & Preloader | Mở trang `/` lần đầu tiên trong phiên trình duyệt mới | Hiện màn hình chờ thương hiệu `BrandPreloader`, sau đó tắt và không lặp lại khi chuyển trang nội bộ | `sessionStorage('lame_preloader_seen')` lưu trạng thái chuẩn ([BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx)) | **`PASS`** |
| **CW-IT02** | Tìm kiếm & Lọc thực đơn | Trên `/menu`, gõ từ khóa có dấu `"Wagyu"` kết hợp lọc giá `"Trên 900.000 ₫"` và bật `"Tuyệt tác Bếp trưởng"` | Danh sách lọc tức thì còn đúng các món khớp cả 3 điều kiện; bấm `"X"` xóa từ khóa khôi phục danh sách | Kiểm tra thực tế trên `:8084/menu` và logic `useMemo` tại [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx#L61-L84) | **`PASS`** |
| **CW-IT03** | Tìm kiếm không dấu | Trên `/menu`, gõ từ khóa tiếng Việt không dấu `"tom hum"` hoặc `"bo wagyu"` | Tìm thấy món *"Tôm Hùm Xanh..."* / *"Thăn Ngoại Bò Wagyu..."* | Trả về `0` món (hiện Empty State) vì hàm lọc dùng `.toLowerCase().includes(q)` chưa chuẩn hóa bỏ dấu Unicode (`MenuPage.tsx#L77-L80`) | **`FAIL` (UX)** |
| **CW-IT04** | Empty State thực đơn | Lọc điều kiện không có món nào khớp, sau đó nhấn nút `"Đặt Lại Bộ Lọc"` | Hiện thông báo rỗng lịch sự và nút `"Đặt Lại Bộ Lọc"` đưa cả 4 bộ lọc về mặc định | Hàm `resetFilters()` (`MenuPage.tsx#L97-L102`) đưa `query=''`, `selectedCatId=0`, `priceBand='ALL'`, `onlySignature=false` | **`PASS`** |
| **CW-IT05** | Error State khi mất API | Máy chủ Backend ngừng phản hồi khi khách mở `/menu` hoặc `/` | Hiển thị thông báo mất kết nối kèm nút `"Thử lại"` | `StoreContext` có gán `error` (`StoreContext.tsx#L120`), nhưng `MenuPage` không đọc `error` mà hiển thị nhầm *"Không tìm thấy món ăn phù hợp bộ lọc"*! | **`FAIL` (`[FE-BUG-01]`)** |
| **CW-IT06** | Chi tiết món & Khẩu vị | Bấm vào thẻ món trên `/` hoặc `/menu` → chọn 2 chip khẩu vị + gõ ghi chú riêng → bấm `"Thêm vào khay"` | Mở `DishDetailModal`, ghép các chip + ghi chú bằng dấu phẩy, đóng modal, mở `CartDrawer` và bật Toast xanh | Xác minh tại [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx#L73-L91) và kiểm tra mở thực tế trên trình duyệt | **`PASS`** |
| **CW-IT07** | Giỏ hàng — Trần tồn kho | Bấm nút `+` tăng số lượng món vượt quá `stock_quantity` khả dụng | Khóa nút `+` tại ngưỡng `maxStock` và bật Toast báo đạt giới hạn tồn kho | Kiểm tra tại `DishDetailModal.tsx#L308-L309`, `MenuPage.tsx#L366-L372` và `CartDrawer.tsx#L323` | **`PASS`** |
| **CW-IT08** | Giỏ hàng — Trùng món khác ghi chú | Thêm 1x Wagyu ghi chú `"Medium Rare"`, sau đó mở lại món Wagyu thêm 1x ghi chú `"Well Done"` | Tách 2 dòng riêng hoặc giữ rõ số lượng từng độ chín | `CartContext.addItem` (`CartContext.tsx#L93-L122`) tìm theo `product_id` nên gộp thành `2x Wagyu` với ghi chú nối chuỗi `"Medium Rare, Well Done"` | **`PARTIAL`** |
| **CW-IT09** | Giỏ hàng — Bấm nhanh liên tiếp | Bấm liên tục nút `"+ CHỌN MÓN"` trong cùng chu kỳ cập nhật React 19 | Trả về `true`/`false` chính xác theo tồn kho thực | Biến `let added = false` gán bên trong `setItems(prev => ...)` (`CartContext.tsx#L91-L125`) có thể trả `false` giả khi React 19 hoãn chạy updater | **`FAIL` (`[FE-BUG-03]`)** |
| **CW-IT10** | Mã giảm giá & Đơn tối thiểu | Chọn mã `NOCTURNE15` hoặc `LAME200` khi tổng giỏ hàng thấp hơn `min_order` | Không trừ tiền và hiển thị dòng cảnh báo vàng nêu rõ mức đơn tối thiểu cần đạt | `evaluateDiscount` (`CartContext.tsx#L191-L197`) trả về `reason`, hiển thị tại `CartDrawer.tsx#L385-L387` | **`PASS`** |
| **CW-IT11** | Gọi món tại bàn — Lượt 1 & Lượt 2 | Khách tại bàn `T1` gửi đơn lượt 1 thành công; 15 phút sau chọn thêm món tráng miệng để gửi lượt 2 cho cùng bàn `T1` | Khách vẫn chọn được bàn `T1` của mình để gọi thêm món vào hóa đơn đang mở | Lượt 1 `PASS`; sang lượt 2 bàn `T1` đã chuyển `OCCUPIED` nên biến mất khỏi dropdown `CartDrawer.tsx#L71` và bị Backend chặn `409 TABLE_OCCUPIED` (`server.dart#L5574`) | **`FAIL` (`[FE-BUG-02]`)** |
| **CW-IT12** | Validation Form Đặt bàn | Bỏ trống Họ tên / nhập SĐT `"123"` / nhập Email `"sai-dinh-dang"` rồi bấm `"Xác Nhận Đặt Bàn Ngay"` | Chặn gửi API, viền đỏ từng ô lỗi, hiện thông báo lỗi cụ thể dưới từng trường + Toast đỏ | Hàm `validateForm()` (`ReservationPage.tsx#L158-L174`) kiểm tra đủ tên `>=2`, regex SĐT `8-20` số, regex Email và khung giờ trống | **`PASS`** |
| **CW-IT13** | Đặt bàn kèm món trong Giờ vàng | Trong khung Giờ vàng, đính kèm món đang giảm giá vào phiếu Đặt bàn và gửi lên hệ thống | Tổng tiền món đặt trước trên phiếu xác nhận khớp với giá tạm tính lúc đặt | Trước khi bấm hiện giá đã giảm Giờ vàng (`ReservationPage.tsx#L767`), nhưng vé trả về từ `POST /public/reservations` tính theo giá gốc (`luxury_module.dart#L1312`) | **`PARTIAL`** |
| **CW-IT14** | Tra cứu & Hủy lịch đặt bàn | Nhập mã `RSV-000000` không tồn tại → báo lỗi `404`; với lịch hợp lệ bấm `"Hủy lịch hẹn này"` 2 lần nhanh | Mã sai bật Toast đỏ; nút Hủy có hỏi xác nhận và khóa chống bấm đúp | Mã sai trả `HTTP 404` bật Toast chuẩn; tuy nhiên nút `"Hủy lịch hẹn này"` (`ReservationPage.tsx#L249-L269`) hủy thẳng không confirm và không khóa nút khi đang gửi | **`PARTIAL` (`[FE-BUG-06]`)** |
| **CW-IT15** | Validation Form Liên hệ | Nhập tin nhắn `< 10` ký tự hoặc thiếu Email rồi bấm `"Gửi Yêu Cầu Tới Nhà Hàng"` | Chặn submit, báo lỗi đỏ dưới từng ô, không gọi `POST /public/contacts` | Kiểm chứng tại [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L26-L42) | **`PASS`** |
| **CW-IT16** | Duy trì trạng thái khi tải lại (`F5`) | Thêm 2 món vào giỏ + chọn mã giảm giá + lọc thực đơn trên `/menu`, sau đó bấm `F5` tải lại trình duyệt | Giữ nguyên giỏ hàng, cập nhật giá mới nhất và giữ mã giảm giá | Giỏ hàng `items` giữ trong `sessionStorage`, **nhưng mất `selectedCouponCode`**, mất bộ lọc `/menu`, và `items` giữ nguyên giá snapshot cũ không đồng bộ lại từ API | **`PARTIAL` (`[FE-BUG-10]`)** |

---

## 2. Kịch Bản Kiểm Thử Trên APP-02: Admin & POS Dashboard (`http://localhost:8083`)

| Mã Test | Nhóm Kiểm Thử | Kịch Bản Thao Tác & Điều Kiện Biên | Kết Quả Mong Đợi | Kết Quả Thực Tế & Bằng Chứng | Đánh Giá |
|---|---|---|---|---|---:|
| **AD-IT01** | Validation & Submit Đăng nhập | Nhập email sai định dạng / bỏ trống mật khẩu / nhập sai mật khẩu trên `/#/login` | Chặn submit ở client khi sai định dạng; hiện hộp lỗi đỏ và mở khóa nút khi sai mật khẩu (`401`) | Kiểm chứng tại [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart#L306-L390); nút khóa `loading ? null : submit` chống bấm đúp | **`PASS`** |
| **AD-IT02** | Hết hạn phiên (`HTTP 401`) | Token nhân viên hết hạn hoặc tài khoản bị Admin khóa khi đang thao tác trên trang nội bộ | Tự xóa phiên `SharedPreferences` và đưa ngay về `/#/login` | Xác minh trong `Api._handle` ([api.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/api.dart#L106-L114)) gọi `onUnauthorized` (`main.dart#L20`) | **`PASS`** |
| **AD-IT03** | Dashboard Lọc khoảng ngày | Đổi kỳ xem giữa `Hôm nay`, `7 ngày qua`, `Tháng này` và chọn lịch tùy chỉnh trên `/#/dashboard` | Tải lại biểu đồ, 4 thẻ KPI, Top món và Đơn gần đây với thanh tiến độ mượt | Kiểm chứng trực tiếp trên `:8083/#/dashboard` và [date_range_bar.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/date_range_bar.dart) | **`PASS`** |
| **AD-IT04** | POS Cô lập giỏ nháp theo từng bàn | Chọn `Bàn 1` thêm 2 món + nhập ghi chú → chuyển sang `Bàn 2` thêm 1 món khác → quay lại `Bàn 1` | Giỏ nháp, mã giảm giá và ghi chú của `Bàn 1` và `Bàn 2` tách biệt hoàn toàn không lẫn nhau | Lưu theo `Map<int, _TablePosDraft> _draftsByTable` ([sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart#L109-L136)) | **`PASS`** |
| **AD-IT05** | POS Lưu đơn kèm Coupon trên bàn đã có đơn mở | `Bàn 1` đang có đơn mở `600.000đ`; gọi thêm món `250.000đ`, chọn coupon yêu cầu tối thiểu `800.000đ`, bấm **`Lưu đơn`** | Mã giảm giá được gửi kèm `POST /orders` và áp dụng trên tổng gộp `850.000đ` | Khung hóa đơn hiển thị đã giảm giá, nhưng `_saveCurrentOrderToTable` (`sale_layout_page.dart#L699`) kiểm tra `_cartSubtotal` (`250k < 800k`) nên bỏ qua không gửi `couponCode`! (Chỉ khi bấm `Thanh toán` mới gửi đúng) | **`FAIL` (`[FE-BUG-05]`)** |
| **AD-IT06** | POS Tải lại trang (`F5`) khi đang nhặt món | Thu ngân chọn 5 món vào khay tạm tính của `Bàn 3` (chưa bấm *Lưu đơn*), sau đó vô tình nhấn `F5` | Giữ lại hoặc cảnh báo mất giỏ nháp | `_draftsByTable` chỉ nằm trong bộ nhớ RAM của `State`, tải lại trang làm mất toàn bộ món chưa lưu | **`PARTIAL` (`[FE-BUG-10]`)** |
| **AD-IT07** | POS Bố trí nút bán trùng lặp & Phân quyền Cashier | (a) Đăng nhập `CASHIER` bật *Bố trí nút bán*; (b) Thêm cùng 1 món 2 lần vào Trang 1 | (a) Ẩn chế độ sửa với `CASHIER`; (b) Cảnh báo món đã có trên trang | (a) `CASHIER` vẫn mở được giao diện sửa nhưng khi lưu bị lỗi `403`; (b) Cho phép tạo nhiều ô trùng cùng `product_id` trên cùng một trang | **`PARTIAL`** |
| **AD-IT08** | Lễ tân Tạo lịch đặt bàn & Bấm đúp Nhận khách | (a) Bấm `"Đặt bàn mới"` để trống tên rồi bấm Lưu; (b) Bấm đúp 2 lần nhanh vào `"Nhận khách → Mở POS"` | (a) Báo lỗi ngay trên form không đóng modal; (b) Khóa nút ngay từ lần bấm đầu tiên | (a) Hộp thoại đóng mất dữ liệu rồi mới hiện SnackBar lỗi; (b) Không có biến khóa nên bắn 2 request `POST .../seat`, request thứ 2 báo lỗi đỏ `TABLE_OCCUPIED`! | **`FAIL` (`[FE-BUG-06]`)** |
| **AD-IT09** | Lễ tân Tìm kiếm & Hủy lịch đặt bàn | Gõ tên khách vào ô tìm kiếm trên `/#/reservations`; bấm nút `"Hủy lịch"` trên 1 thẻ đặt bàn | Lọc ngay khi gõ; hỏi xác nhận trước khi hủy lịch của khách | Ô tìm kiếm không chạy khi gõ mà bắt buộc nhấn `Enter` (`reservations_page.dart#L614`); nút `"Hủy lịch"` (`#L841`) hủy ngay lập tức không hỏi xác nhận! | **`FAIL` (`[FE-BUG-08]`)** |
| **AD-IT10** | CRUD Phân cấp Nhóm hàng 2 tầng | Trên `/#/categories`, thử chọn chính nó làm nhóm cha hoặc chọn nhóm con cấp 2 làm nhóm cha | Khóa/ẩn lựa chọn không hợp lệ trên `LookupDropdown` và chặn ở Backend | `CategoryTree.buildValidParentOptions` (`crud_page.dart#L1123`) + `server.dart#L3202-L3233` chặn chặt cả 2 đầu | **`PASS`** |
| **AD-IT11** | CRUD Tải ảnh món ăn từ máy | Trong hộp thoại Thêm/Sửa `/#/products`, chọn tệp ảnh từ máy tính | Hiện ảnh xem trước tức thì + vòng xoay tải lên `POST /uploads/image`, tự điền đường dẫn vào ô URL | Xác minh đầy đủ trong `_ProductImagePickerField` (`crud_page.dart#L2447-L2484`) | **`PASS`** |
| **AD-IT12** | CRUD Cột Boolean mới (`is_featured`, `is_approved`) | Mở hộp thoại Sửa trên `/#/products` hoặc `/#/reviews`, sửa trường *Món nổi bật* / *Duyệt hiển thị* | Hiển thị Dropdown `Có / Không` giống `is_active` và `is_available` | `_choiceOptionsFor` (`crud_page.dart#L662-L672`) bỏ sót `is_featured` và `is_approved`, làm hiện ô nhập chữ thô; gõ chữ `"true"` sẽ gây lỗi SQL! | **`FAIL` (`[FE-BUG-11]`)** |
| **AD-IT13** | CRUD Hộp thư Liên hệ (`/#/contacts`) | Bấm nút Sửa trên 1 tin nhắn liên hệ để đổi trạng thái sang `REPLIED` và ghi chú xử lý | Lưu cập nhật qua `PUT /contacts/<id>` thành công | Bị chặn cứng ở `_validate` (`crud_page.dart#L621-L625`): báo lỗi *"Giá trị hợp lệ: AVAILABLE, OCCUPIED, RESERVED, DISABLED"*! | **`FAIL` (`[UI-BUG-02]`)** |
| **AD-IT14** | CRUD Xóa mềm → Kiểm tra liên kết → Khôi phục | Xóa 1 bản ghi kèm lý do `< 3` ký tự (bị chặn) → nhập lý do hợp lệ → sang `/#/void-reasons` bấm *Hoàn lại* hoặc *Xóa luôn* | Chuyển vào thùng rác, kiểm tra khóa ngoại (`GET .../relations`) trước khi xóa cứng, khóa dòng đang xử lý bằng `_busyTrashId` | Kiểm chứng tại `crud_page.dart#L2379-L2382` và `void_reasons_page.dart#L153-L215` + `p0_critical_test.dart` (`PASS`) | **`PASS`** |
| **AD-IT15** | CRUD Phân trang & Trần 500 dòng | Tìm kiếm khi đang ở Trang 3 → tự quay về Trang 1; dữ liệu vượt quá 500 bản ghi | Phân trang đầy đủ toàn bộ dữ liệu trong DB | Reset về Trang 1 chuẩn (`crud_page.dart#L1872`), nhưng `GET /<entity>` chỉ lấy tối đa `500` dòng mặc định không phân trang phía Server (`[FE-BUG-09]`) | **`PARTIAL`** |
| **AD-IT16** | Nhân sự — Khóa tài khoản & Đổi mật khẩu | Khóa tài khoản nhân viên trên `/#/employees` hoặc sửa nhân viên bỏ trống ô mật khẩu mới | Hỏi xác nhận nguy hiểm trước khi khóa; khi sửa bỏ trống mật khẩu thì giữ nguyên mật khẩu cũ | Xác minh tại `employees_page.dart#L146-L160` và `#L906`, `#L1026` | **`PASS`** |
| **AD-IT17** | Phân quyền — Thay đổi quyền khi nhân viên đang online | Admin tắt quyền `coupons.write` của `MANAGER` trên `/#/roles`; cửa sổ của `MANAGER` bấm `F5` | Giao diện của `MANAGER` ẩn ngay nút Thêm/Sửa trên `/#/coupons` sau khi `F5` | `MANAGER` vẫn thấy nút Thêm/Sửa vì `AuthStore` đọc quyền cũ trong `SharedPreferences` mà không gọi `GET /me` khi tải lại ứng dụng (`[FE-BUG-07]`) | **`FAIL` (`[FE-BUG-07]`)** |
| **AD-IT18** | Cấu hình cửa hàng (`/#/store-settings`) | Mở trang `/#/store-settings` trên trình duyệt thực tế | Hiển thị đầy đủ thông tin hiện hành của nhà hàng *L'Âme & Lửa* | Báo lỗi đỏ `HTTP 500` (`Instance of 'Blob'`), toàn bộ các ô bị bỏ trống; nếu bấm Lưu sẽ ghi đè chuỗi rỗng vào DB! | **`FAIL` (`[UI-BUG-01]`)** |
| **AD-IT19** | Sao lưu & Khôi phục (`/#/backup`) | Bấm `"Tạo bản sao lưu mới"` và bấm `"Khôi phục bản này"` | Khóa toàn bộ nút bằng cờ `busy` khi đang chạy; khôi phục bắt buộc qua hộp thoại cảnh báo đỏ | Kiểm chứng tại [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart#L84-L123) | **`PASS`** |
| **AD-IT20** | Bộ kiểm thử tự động Widget & Responsive hiện có | Chạy `flutter test` và `npm run build` | Toàn bộ bài test giao diện & biên dịch vượt qua 100% | `26/26` test trong `widget_test.dart` & `responsive_audit_test.dart` đạt `PASS`; `tsc --noEmit` & Vite build của `customer-web` đạt `0` lỗi | **`PASS`** |

---

## 3. Danh Mục Mã Lỗi Chức Năng Mới Ghi Nhận Ở Giai Đoạn 5

1. **`[FE-BUG-01]` (High):** Customer Website không hiển thị trạng thái `StoreContext.error` khi mất kết nối API (trang `/menu` báo nhầm *"Không tìm thấy món ăn phù hợp bộ lọc"*, trang `/` hiện số bàn mặc định giả `8/8`).
2. **`[FE-BUG-02]` (High):** Khách đang ngồi ăn tại bàn (`OCCUPIED`) hoặc khách có bàn đặt trước (`RESERVED`) bị chặn không thể gọi món / gọi thêm món lượt 2 trên `CartDrawer` (`CartDrawer.tsx#L71` & `server.dart#L5574`).
3. **`[FE-BUG-03]` (Medium):** `CartContext.addItem` gán biến trả về bên trong updater `setItems` bất đồng bộ của React 19, có thể trả về `false` sai khi cập nhật dồn.
4. **`[FE-BUG-04]` (Medium):** Lệch quy tắc Validation giữa các phân hệ (SĐT `8–20` ký tự ở Public vs `8–15` số ở Admin; hộp thoại đặt bàn Admin chỉ cho chọn số khách chẵn `2..12` và không có `Form` validator; `/events` & `/reviews` thiếu khai báo `_required` và `_numeric['rating']`).
5. **`[FE-BUG-05]` (Medium):** Nút `"Lưu đơn"` trên POS (`sale_layout_page.dart#L699`) kiểm tra điều kiện đơn tối thiểu của mã giảm giá trên `_cartSubtotal` thay vì `_discountEligibleGross`, làm rớt mã giảm giá khi gọi thêm món vào bàn đã có đơn mở.
6. **`[FE-BUG-06]` (Medium):** Thiếu cờ khóa chống bấm đúp (`busy`/`submitting`) và thiếu hộp thoại xác nhận hủy lịch trên `ReservationsPage` (Admin) và nút `"Hủy lịch hẹn này"` trên `ReservationPage.tsx` (Customer).
7. **`[FE-BUG-07]` (Medium):** Frontend Admin không gọi `GET /me` để làm mới danh sách `permissions` khi tải lại trang, khiến thay đổi phân quyền trên `/#/roles` không có hiệu lực trên giao diện nhân viên đang đăng nhập.
8. **`[FE-BUG-08]` (Low–Medium):** Ô tìm kiếm trên cả hai Frontend phân biệt dấu tiếng Việt (gõ không dấu không ra món); riêng ô tìm kiếm của `ReservationsPage` chỉ chạy khi nhấn `Enter` thay vì lọc tức thì như toàn hệ thống.
9. **`[FE-BUG-09]` (Low–Medium):** Phân trang của `CrudPage` cắt trang trên RAM từ tập tối đa `LIMIT 500` dòng mặc định của Backend thay vì phân trang phía Server.
10. **`[FE-BUG-10]` (Low–Medium):** Tải lại trang (`F5`) trên Customer Website làm mất `selectedCouponCode` và giữ nguyên giá snapshot cũ trong `sessionStorage`; tải lại trang trên POS làm mất giỏ món nháp `_draftsByTable`.
11. **`[FE-BUG-11]` (Medium):** Hai cột boolean `is_featured` (`/products`) và `is_approved` (`/reviews`) bị bỏ sót khỏi `_choiceOptionsFor`, `_normalize` và `_renderCell` trong `crud_page.dart`, hiển thị thành ô nhập chữ tự do thay vì Dropdown chọn trạng thái.


---
