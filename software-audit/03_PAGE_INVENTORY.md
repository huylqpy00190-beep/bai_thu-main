# 03_PAGE_INVENTORY — KIỂM KÊ TRANG GIAO DIỆN, COMPONENT & KIỂM TOÁN UI TRỰC TIẾP (GIAI ĐOẠN 3)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 3 (Kiểm kê 33 trang có route hoạt động + 3 ngăn kéo/overlay toàn cục + 2 route redirect + 2 trang Flutter cũ mồ côi = 40 đơn vị giao diện, cùng danh mục Component tái sử dụng).

---

<!-- Nguồn thành phần 1/3: PAGE_INVENTORY.md -->

# PAGE INVENTORY — KIỂM KÊ TOÀN BỘ TRANG GIAO DIỆN (AUDIT GIAI ĐOẠN 3)

- **Phạm vi khảo sát:** Toàn bộ các trang có route trực tiếp, các chế độ xem ngăn kéo trượt (Slide-over Views), các route chuyển hướng (Redirect Routes) và cả các trang mồ côi/không còn gắn trên menu trong cả 2 ứng dụng:
  - **APP-01: Customer Website** (`myapp/customer-web` — `http://localhost:8084`, sử dụng `BrowserRouter` đường dẫn sạch `/...`).
  - **APP-02: Admin & POS Dashboard** (`myapp/frontend` — `http://localhost:8083`, sử dụng `GoRouter` hash URL `/#/...` trên Web).

---

## 1. Bảng Đối Chiếu Nhanh Theo 11 Nhóm Trang Trọng Tâm Yêu Cầu Kiểm Toán

| Nhóm trang yêu cầu kiểm tra | Trên APP-01: Customer Website (`:8084`) | Trên APP-02: Admin & POS Dashboard (`:8083`) |
|---|---|---|
| **1. Trang chính** | `CW-P01` (`/`) — `HomePage` | `AD-P01` (`/` → Redirect `/login` hoặc `/dashboard`/`/layout`) & `AD-P04` (`/dashboard`) + `AD-P31` (`LandingPage` cũ đã gỡ route) |
| **2. Trang đăng nhập** | *Không có (Khách không cần đăng nhập)* | `AD-P02` (`/login`) — `LoginPage` |
| **3. Trang đăng ký** | *Không có (Khách không cần tài khoản)* | `AD-P03` (`/register` → Hard Redirect về `/login`; nhánh UI `registerMode` ẩn trong `LoginPage`) |
| **4. Trang thực đơn** | `CW-P02` (`/menu`) — `MenuPage` | `AD-P16` (`/products`), `AD-P17` (`/categories`) & tab *Chọn món* trên `AD-P05` (`/layout`) + `AD-P32` (`CustomerHomePage` cũ đã gỡ route) |
| **5. Trang chi tiết món ăn** | `CW-P03` (Ngăn kéo `DishDetailModal` mở từ `/` & `/menu`) | Hộp thoại Sửa mặt hàng trên `AD-P16` (`/products`) & BottomSheet/Dialog chi tiết món trong `AD-P32` |
| **6. Trang giỏ hàng** | `CW-P04` (Ngăn kéo `CartDrawer` — *Khay Tuyển Chọn* toàn cục) | Khay Hóa đơn tạm tính (`_TablePosDraft`) theo từng bàn trên `AD-P05` (`/layout`) |
| **7. Trang đặt bàn** | `CW-P05` (`/reservation` — Tab *Đặt bàn mới*) | `AD-P06` (`/reservations` — `ReservationsPage`) |
| **8. Trang thanh toán** | Chế độ *Gọi món tại bàn* & *Đặt trước kèm bàn* trong `CW-P04` (`CartDrawer`) | Hộp thoại *Xác nhận thu tiền* trên `AD-P05` (`/layout`) & trang `AD-P15` (`/payments`) |
| **9. Trang tra cứu đơn** | Tab *Tra cứu mã đặt bàn* trên `CW-P05` (`/reservation`) & khung theo dõi đơn `KH-xxxx` trong `CW-P04` (`CartDrawer`) | Trang `AD-P14` (`/orders`) & tab *Đơn* trên `AD-P05` (`/layout`) |
| **10. Trang liên hệ** | `CW-P07` (`/contact`) — `ContactPage` | `AD-P26` (`/contacts` — Hộp thư liên hệ) |
| **11. Trang quản trị & trang khác** | `CW-P06` (`/about` — Giới thiệu), `CW-P08` (`*` → Redirect `/`) | Toàn bộ 28 trang quản trị trong `ShellRoute` (`AD-P04` → `AD-P30`) + 2 trang cũ không còn trên menu (`AD-P31`, `AD-P32`) |

---

## 2. Chi Tiết Từng Trang Trên APP-01: Customer Website (`myapp/customer-web`)

### CW-P01 — Trang Chủ (`HomePage`)
1. **Tên trang:** Trang Chủ Nghệ Thuật (*L'Âme & Lửa*)
2. **URL / Route:** `/`
3. **File chứa giao diện:** [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx), [HeroSection.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/home/HeroSection.tsx)
4. **Component sử dụng:** `Header`, `HeroSection`, `SectionHeading`, `SplitTextHeading`, `Reveal`, `ParallaxImage`, `MagneticButton`, `Footer`, `MobileBottomDock`, `BrandPreloader`, `CustomCursor`, `SmoothScrollAndOrb`
5. **Nhóm người dùng truy cập:** Công khai (`Customer` & mọi người dùng)
6. **Các nút bấm:** `Đặt Bàn Trực Tuyến` (`/reservation`), `Khám Phá Thực Đơn` (`/menu`), thẻ nổi `Tuyệt tác Bếp trưởng` (mở chi tiết món), `Khám Phá Câu Chuyện` (`/about`), `Xem Toàn Bộ Thực Đơn`, `Thêm vào khay`, `Chi tiết khẩu vị`, `+ CHỌN MÓN`, `Trải Nghiệm Tối Nay`, `Đặt bàn khu vực này` (`/reservation?area=<id>`), các tab chuyển đánh giá khách hàng (`01..04`), link CTA từng sự kiện, các vé lưu Mã ưu đãi (`NOCTURNE15`, `LAME200`).
7. **Các form:** Không có form nhập liệu trực tiếp trên trang.
8. **Các popup / modal:** Kích hoạt `DishDetailModal` (khi chạm vào món), `CartDrawer` (khi lưu mã ưu đãi/mở khay món), `CurtainMenu` toàn màn hình (khi bấm `MENU`) và Toast thông báo góc dưới.
9. **Thành phần dữ liệu:** Tên/khẩu hiệu/giờ mở cửa/địa chỉ nhà hàng, bộ đếm bàn trống trực tiếp (`available_tables / total_tables`), băng rôn Giờ vàng, 6 món `is_featured`, 3 khu vực bàn ăn kèm số bàn trống, danh sách đánh giá đã duyệt, danh sách sự kiện và mã giảm giá đang hiệu lực.
10. **API liên quan:** `GET /api/public/showcase`, `GET /api/public/menu`, `GET /api/public/tables`, `WS /api/public/ws`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Hoàn thiện 100%)**

---

### CW-P02 — Trang Thực Đơn (`MenuPage`)
1. **Tên trang:** Thực Đơn Đương Đại & Đặt Món
2. **URL / Route:** `/menu`
3. **File chứa giao diện:** [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx)
4. **Component sử dụng:** `SectionHeading`, `Reveal`, `Header`, `Footer`, `MobileBottomDock`, `DishDetailModal`, `CartDrawer`
5. **Nhóm người dùng truy cập:** Công khai (`Customer`)
6. **Các nút bấm:** Các chip chọn nhanh Mã ưu đãi, nút xóa từ khóa tìm kiếm (`X`), 4 nút lọc khoảng giá (`Mọi mức giá`, `Dưới 400.000 ₫`, `400.000 ₫ – 900.000 ₫`, `Trên 900.000 ₫`), nút bật `Tuyệt tác Bếp trưởng`, dải tab danh mục món ăn, nút `+ CHỌN MÓN`, bộ tăng giảm `- / +` trên từng thẻ món, nút `Đặt Lại Bộ Lọc` (khi rỗng), nút `Mở Khay Tuyển Chọn & Đặt Món`.
7. **Các form:** Ô tìm kiếm tức thì `input[type="search"]` lọc theo tên món, mô tả, nhóm hàng và nhãn ẩm thực.
8. **Các popup / modal:** Mở `DishDetailModal` khi bấm vào ảnh/tên món; mở `CartDrawer` khi bấm nút khay món.
9. **Thành phần dữ liệu:** Cây danh mục món ăn, danh sách món ăn gom theo nhóm, giá gốc & giá sau Giờ vàng, thời gian chuẩn bị (`prep_time_minutes`), số lượng phần còn lại khả dụng (`stock_quantity`), nhãn `TẠM HẾT HÀNG`.
10. **API liên quan:** `GET /api/public/menu`, `GET /api/public/products/<id>`, `WS /api/public/ws`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Hoàn thiện 100%)**

---

### CW-P03 — Ngăn Kéo Chi Tiết Món Ăn (`DishDetailModal` — Mở Không Qua URL Riêng)
1. **Tên trang:** Chi Tiết Món Ăn (*Dish Atelier Slide-Over*)
2. **URL / Route:** Không có URL riêng (kích hoạt qua state `activeDishId` trong `StoreContext` trên `/` và `/menu`)
3. **File chứa giao diện:** [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx)
4. **Component sử dụng:** `DishDetailModal` (tích hợp Skeleton loading, Taste Note Chips, Pairings List, Quantity Stepper)
5. **Nhóm người dùng truy cập:** Công khai (`Customer`)
6. **Các nút bấm:** Nút đóng `X` (hoặc phím `Escape` / chạm nền mờ), các nút chip chọn gộp tùy chọn khẩu vị (`applicable_notes`), các thẻ chọn chuyển sang món gợi ý kết hợp (`pairings`), nút tăng/giảm số lượng `- / +` (tự khóa theo tồn kho), nút `Thêm vào khay • <Thành tiền>`.
7. **Các form:** Ô nhập `Ghi chú riêng (dị ứng / yêu cầu thêm)` giới hạn `140` ký tự.
8. **Các popup / modal:** Chính là Slide-over Modal toàn chiều cao bên phải (`z-index: 970`); sau khi thêm món tự đóng và mở tiếp `CartDrawer` kèm Toast xác nhận.
9. **Thành phần dữ liệu:** Ảnh lớn món ăn, nhóm món, huy hiệu Signature & Giờ vàng, giá bán/giá gốc, thời gian chế biến, số phần tồn kho, nhãn `dietary_tags`, mô tả nguyên liệu, danh sách khẩu vị từ DB và 3 món ăn gợi ý đi kèm.
10. **API liên quan:** `GET /api/public/products/<id>`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Hoàn thiện 100%)**

---

### CW-P04 — Ngăn Kéo Khay Chọn Món, Gọi Món Tại Bàn & Theo Dõi Đơn (`CartDrawer`)
1. **Tên trang:** Khay Tuyển Chọn, Gửi Đơn Tại Bàn & Tra Cứu Đơn Đang Phục Vụ
2. **URL / Route:** Không có URL riêng (kích hoạt toàn cục qua `isCartOpen` từ nút `Khay món` trên Header hoặc `MobileBottomDock`)
3. **File chứa giao diện:** [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx)
4. **Component sử dụng:** `CartDrawer`
5. **Nhóm người dùng truy cập:** Công khai (`Customer`)
6. **Các nút bấm:** Nút đóng `X`, 2 tab chuyển chế độ (`Đặt trước kèm bàn` / `Gọi món tại bàn`), nút giảm/tăng `- / +`, nút xóa món (`Trash2`), các nút áp dụng Mã ưu đãi (`coupons`), nút `Tiếp Tục Đặt Bàn Kèm Thực Đơn Này` (chuyển sang `/reservation?with_preorder=1`), nút `Gửi Yêu Cầu Gọi Món Xuống Bếp & POS`, nút `Khám Phá Thực Đơn` (khi giỏ rỗng).
7. **Các form:**
   - Ô nhập ghi chú khẩu vị riêng dưới từng món ăn.
   - Khi ở chế độ `Gọi món tại bàn`: Ô `select` chọn bàn trống (`AVAILABLE`), ô nhập `Tên Quý khách`, `Số điện thoại` (có kiểm tra regex) và `Ghi chú chung cho bàn`.
8. **Các popup / modal:** Chính là Slide-over Drawer bên phải; hiển thị hộp thông tin theo dõi đơn đang phục vụ (`KH-xxxx`, tên bàn, trạng thái, tổng tiền) ở đầu ngăn kéo sau khi gửi đơn.
9. **Thành phần dữ liệu:** Danh sách món trong giỏ (`sessionStorage`), danh sách bàn trống trực tiếp, danh sách mã giảm giá, Tạm tính, Thuế VAT, Số tiền ưu đãi, Tổng tạm tính và thông tin đơn `trackedOrder`.
10. **API liên quan:** `GET /api/public/tables`, `POST /api/public/orders`, `GET /api/public/orders/<code_or_id>`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Hoàn thiện 100%)**

---

### CW-P05 — Trang Đặt Bàn Trực Tuyến & Tra Cứu Mã Đặt Bàn (`ReservationPage`)
1. **Tên trang:** Đặt Bàn Trực Tuyến & Tra Cứu Thẻ Đặt Bàn Điện Tử
2. **URL / Route:** `/reservation` (hỗ trợ query `?area=<id>`, `?time=<HH:MM>`, `?occasion=<text>`, `?with_preorder=1`)
3. **File chứa giao diện:** [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx)
4. **Component sử dụng:** `SectionHeading`, `Reveal`, `Header`, `Footer`, `MobileBottomDock`
5. **Nhóm người dùng truy cập:** Công khai (`Customer`)
6. **Các nút bấm:** 2 tab chế độ (`Đặt bàn mới` / `Tra cứu mã đặt bàn`), 5 chip chọn nhanh ngày (`Hôm nay`, `Ngày mai`...), 9 nút tròn chọn số lượng khách (`1..12`), các thẻ chọn Không gian ưu tiên (`areas`), lưới 14 nút chọn Khung giờ (`11:00–21:00`, tự khóa nút đã qua giờ hoặc kín chỗ), 5 chip chọn Dịp dùng bữa, nút `Xác Nhận Đặt Bàn Ngay`, nút `Kiểm Tra Trạng Thái Đặt Bàn`, nút `Hủy lịch hẹn này` và `Đặt Thêm Lịch Mới`.
7. **Các form:**
   - **Form Đặt bàn mới:** `input[type="date"]`, `Danh xưng & Họ tên *`, `Số điện thoại xác nhận *`, `Email`, `Lưu ý dị ứng thực phẩm / Khẩu vị`, `textarea` Yêu cầu trang trí, `checkbox` Đính kèm món trong Khay đặt trước.
   - **Form Tra cứu mã đặt bàn:** `Mã đặt bàn (RSV-XXXXXX) *`, `Số điện thoại đặt bàn`.
8. **Các popup / modal:** Thẻ Đặt Bàn Điện Tử (`res-pass-card`) hiển thị trực tiếp sau khi đặt thành công hoặc tra cứu thành công, kèm Toast phản hồi.
9. **Thành phần dữ liệu:** Ma trận slot giờ trống thực tế theo sức chứa, danh sách khu vực bàn, Phiếu tóm tắt đặt bàn dính bên phải (Sticky Invitation Summary), trạng thái phiếu đặt (`PENDING`, `CONFIRMED`, `SEATED`, `COMPLETED`, `CANCELLED`) tự làm mới qua WebSocket.
10. **API liên quan:** `GET /api/public/reservations/availability`, `POST /api/public/reservations`, `GET /api/public/reservations/<code>`, `POST /api/public/reservations/<code>/cancel`, `WS /api/public/ws`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Hoàn thiện 100%)**

---

### CW-P06 — Trang Giới Thiệu (`AboutPage`)
1. **Tên trang:** Câu Chuyện Thương Hiệu, Triết Lý & Đội Ngũ Đầu Bếp
2. **URL / Route:** `/about`
3. **File chứa giao diện:** [AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx)
4. **Component sử dụng:** `SectionHeading`, `ParallaxImage`, `Reveal`, `MagneticButton`
5. **Nhóm người dùng truy cập:** Công khai (`Customer`)
6. **Các nút bấm:** `Đặt Bàn Trải Nghiệm` (`/reservation`), `Khám Phá Thực Đơn` (`/menu`).
7. **Các form / popup:** Không có form riêng (dùng chung CurtainMenu & CartDrawer toàn cục).
8. **Thành phần dữ liệu:** Tên nhà hàng & tổng số không gian từ `StoreContext`; 3 trụ cột triết lý ẩm thực, 4 mốc lịch sử (`2018–2026`), 3 hồ sơ Bếp trưởng/Sommelier và 3 khung ảnh không gian (biên tập tĩnh trên UI).
9. **API liên quan:** `GET /api/public/showcase` (qua `StoreContext`)
10. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Nội dung câu chuyện/đầu bếp dạng `UI ONLY` kết hợp thông tin quán động)**

---

### CW-P07 — Trang Liên Hệ (`ContactPage`)
1. **Tên trang:** Liên Hệ & Đặt Tiệc Riêng VIP
2. **URL / Route:** `/contact` (hỗ trợ query `?subject=<text>`)
3. **File chứa giao diện:** [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx)
4. **Component sử dụng:** `SectionHeading`, `Reveal`
5. **Nhóm người dùng truy cập:** Công khai (`Customer`)
6. **Các nút bấm:** Link `MỞ CHỈ ĐƯỜNG GOOGLE MAPS`, khung bản đồ Vector Quận 1 bấm mở Google Maps, link gọi `tel:`, link gửi `mailto:`, nút `Gửi Yêu Cầu Tới Nhà Hàng`, nút `Gửi Thêm Yêu Cầu Khác`.
7. **Các form:** Form Liên hệ có kiểm tra dữ liệu từng trường (`Họ và tên *`, `Số điện thoại`, `Địa chỉ Email *`, `Chủ đề liên hệ`, `Nội dung chi tiết *` tối thiểu 10 ký tự).
8. **Các popup / modal:** Khung xác nhận xanh `Đã Ghi Nhận Thông Điệp` thay thế form sau khi gửi thành công + Toast thông báo.
9. **Thành phần dữ liệu:** Địa chỉ, Hotline, Email, Giờ phục vụ trực tiếp từ `store_settings` và tọa độ bản đồ SVG Quận 1.
10. **API liên quan:** `GET /api/public/showcase`, `POST /api/public/contacts`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED` (Hoàn thiện 100%)**

---

### CW-P08 — Route Dự Phòng (`Fallback Catch-All`)
- **URL / Route:** `*` (mọi đường dẫn không tồn tại, ví dụ `/unknown-route`) → Tự động `<Navigate to="/" replace />` tại [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L73). Đã xác minh thực tế trên trình duyệt trả về Trang chủ `/`.

---

## 3. Chi Tiết Từng Trang Trên APP-02: Admin & POS Dashboard (`myapp/frontend`)

### AD-P01 & AD-P03 — Các Route Chuyển Hướng Bảo Vệ (`/`, `/customer`, `/register`)
- **URL / Route:** `/`, `/customer`, `/register` tại [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart#L31-L62).
- **Hành vi đã kiểm chứng trực tiếp trên `:8083`:** Khi chưa đăng nhập, cả 3 đường dẫn đều chuyển hướng ngay về `/#/login`. Khi đã đăng nhập, tự chuyển về `/#/dashboard` (nếu có `dashboard.read`) hoặc `/#/layout`. Trang `/register` không cho phép truy cập công khai.

---

### AD-P02 — Trang Đăng Nhập Nhân Viên (`LoginPage`)
1. **Tên trang:** Đăng Nhập Hệ Thống Nội Bộ
2. **URL / Route:** `/login` (`/#/login`)
3. **File chứa giao diện:** [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart)
4. **Component sử dụng:** `LoginPage` (2 cột trên Desktop: `_brandPanel` + `_authForm`; 1 cột gọn trên Mobile)
5. **Nhóm người dùng truy cập:** Nhân viên chưa đăng nhập (`ADMIN`, `MANAGER`, `CASHIER`)
6. **Các nút bấm:** Nút mắt ẩn/hiện mật khẩu, nút chính `Đăng nhập hệ thống`.
7. **Các form:** `Form` gồm `Email công việc` và `Mật khẩu` *(Lưu ý kiểm toán: trong file vẫn còn nhánh code ẩn `registerMode` chứa ô `Họ và tên` & `Nhập lại mật khẩu`, nhưng không được gọi từ `GoRouter`)*.
8. **Các popup / modal:** Khung báo lỗi màu đỏ nội tuyến ngay trên form khi sai thông tin hoặc quá giới hạn đăng nhập.
9. **Thành phần dữ liệu:** Tên nhà hàng lấy động từ `GET /public/store`.
10. **API liên quan:** `GET /public/store`, `POST /login`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED`**

---

### AD-P04 — Trang Tổng Quan Kinh Doanh (`DashboardPage`)
1. **Tên trang:** Tổng Quan Kinh Doanh
2. **URL / Route:** `/dashboard` (`/#/dashboard`)
3. **File chứa giao diện:** [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart)
4. **Component sử dụng:** `AppShell`, `DateRangeBar`, `KpiCard`, `LineChart` (`fl_chart`), `AppStates`
5. **Nhóm người dùng truy cập:** `ADMIN`, `MANAGER`, `CASHIER` (các vai trò có `dashboard.read`)
6. **Các nút bấm:** Các chip kỳ báo cáo trên `DateRangeBar` (`Hôm nay`, `7 ngày qua`, `30 ngày qua`, `Tháng này`, `Tùy chỉnh` từ ngày – đến ngày), nút `Tải lại`.
7. **Các form / popup:** Hộp thoại `showDateRangePicker` của Flutter khi chọn kỳ tùy chỉnh.
8. **Thành phần dữ liệu:** 4 thẻ KPI (`Doanh thu thuần`, `Đơn hoàn tất`, `Bàn đang dùng`, `Sản phẩm đang bán`), Biểu đồ đường doanh thu theo ngày, Bảng xếp hạng `Top món bán chạy`, Danh sách `Hoạt động / Đơn gần đây`.
9. **API liên quan:** `GET /dashboard/summary`, `GET /products?limit=1000`, `GET /tables?limit=500`, `GET /reports/orders`
10. **Trạng thái hoàn thiện:** **`IMPLEMENTED`** *(chưa hiển thị 2 trường `pending_reservations` & `today_reservations` mà API đã trả về)*

---

### AD-P05 — Trang Bán Hàng POS & Thanh Toán (`SaleLayoutPage`)
1. **Tên trang:** Màn Hình Bán Hàng POS
2. **URL / Route:** `/layout` (`/#/layout`)
3. **File chứa giao diện:** [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart) (`3.598` dòng)
4. **Component sử dụng:** `AppShell`, `SaleLayoutView`, `ConfirmDialog`, `AppButtons`, `AppStatusChip`, `CouponHelper`, `HappyHourHelper`, `ItemNoteHelper`
5. **Nhóm người dùng truy cập:** `ADMIN`, `MANAGER`, `CASHIER` (`layout.read`)
6. **Các nút bấm:** Bộ lọc khu vực & trạng thái bàn, các thẻ bàn ăn, nút bật chế độ `Bố trí nút bán` (`layout.write`), nút làm mới, thanh lọc nhóm món, thẻ chọn món nhanh, tăng/giảm số lượng món, nút ghi chú khẩu vị từng món, chọn Mã giảm giá, nút `Lưu đơn`, nút `Thanh toán`, nút `Giải phóng bàn` (khi bàn trống đơn), bộ lọc trạng thái đơn trong ca (`ALL`, `OPEN`, `COMPLETED`, `CANCELLED`). Trên Mobile chia thành 3 tab (`Bàn`, `Chọn món`, `Đơn`) kèm thanh nổi `Xem hóa đơn`.
7. **Các form:** Ô tìm kiếm món ăn, ô ghi chú chung cho lượt gọi món, ô nhập tay mã ưu đãi.
8. **Các popup / modal:**
   - Hộp thoại chọn gộp Ghi chú khẩu vị cho từng món.
   - Hộp thoại chọn / nhập Mã giảm giá.
   - Hộp thoại **Xác nhận thu tiền (Trang/Modal Thanh toán POS)**: chọn Hình thức thanh toán (`Tiền mặt`, `Thẻ`, `Chuyển khoản`, `MoMo`), kiểm tra Tạm tính + Thuế VAT + Giảm giá + Tổng thanh toán.
   - Hộp thoại ghim món & chọn màu sắc bố trí nút bán nhanh (`sale_screen_layout`) và BottomSheet Hóa đơn trên Mobile.
9. **Thành phần dữ liệu:** Sơ đồ bàn trực tiếp (có huy hiệu `Đơn khách mới!`), danh sách mặt hàng kèm tồn kho khả dụng & giá Giờ vàng, Khay hóa đơn tách riêng gồm `ĐƠN ĐANG PHỤC VỤ TẠI BÀN` + `MÓN GỌI THÊM (CHƯA LƯU)` (cô lập nháp theo từng `table_id`), danh sách đơn hàng gần đây.
10. **API liên quan:** `GET/POST/PUT/DELETE /layout`, `PUT /layout/reorder`, `GET /products`, `/categories`, `/tables`, `/areas`, `/payment-methods`, `/coupons`, `/item-notes`, `/happy-hours`, `/reports/orders`, `POST /orders`, `POST /orders/<id>/checkout`, `POST /tables/<id>/checkout`, `PUT /tables/<id>/status`, `WS /ws`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED`**

---

### AD-P06 — Trang Quản Lý Đặt Bàn & Đón Khách (`ReservationsPage`)
1. **Tên trang:** Quản Lý Đặt Bàn & Đón Khách
2. **URL / Route:** `/reservations` (`/#/reservations`)
3. **File chứa giao diện:** [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart)
4. **Component sử dụng:** `AppShell`, `ReservationsPage`
5. **Nhóm người dùng truy cập:** `ADMIN`, `MANAGER`, `CASHIER` (`reservations.read` / `reservations.write`)
6. **Các nút bấm:** `Tải lại`, `+ Đặt bàn mới`, 6 `ChoiceChip` lọc trạng thái (`Tất cả`, `Chờ duyệt`, `Đã giữ bàn`, `Đang ngồi`, `Hoàn tất`, `Đã hủy`), `FilterChip` lọc `Hôm nay`, các nút trên từng phiếu: `Duyệt & Xếp bàn` / `Đổi bàn xếp`, `Nhận khách → Mở POS`, `Mở đơn POS <mã>`, `Đánh dấu Hoàn tất`, `Hủy lịch`.
7. **Các form:** Ô tìm kiếm (`mã RSV, tên khách, SĐT`); Form trong hộp thoại tạo đặt bàn mới; Form trong hộp thoại xếp bàn & ghi chú Lễ tân.
8. **Các popup / modal:** `AlertDialog` Tạo lịch đặt bàn mới; `AlertDialog` Duyệt & Xếp bàn; `AlertDialog` Chọn bàn mở POS (nếu phiếu chưa gán bàn trước đó); SnackBar kèm nút tắt `Mở POS`.
9. **Thành phần dữ liệu:** 4 thẻ KPI (`Chờ xác nhận`, `Đã giữ bàn`, `Đang ngồi POS`, `Lịch hôm nay`), danh sách phiếu đặt bàn kèm khu vực, tên bàn, yêu cầu dịp đặc biệt và chi tiết danh sách món khách đã đặt trước (`items`).
10. **API liên quan:** `GET/POST /reservations`, `PUT /reservations/<id>`, `POST /reservations/<id>/seat`, `GET /tables`, `GET /areas`, `WS /ws`
11. **Trạng thái hoàn thiện:** **`IMPLEMENTED`** *(chưa ẩn nút ghi trên UI nếu thu hồi `reservations.write`)*

---

### AD-P07 — Trang Quản Lý Nhân Viên (`EmployeesPage`)
1. **Tên trang:** Quản Lý Nhân Viên
2. **URL / Route:** `/employees` (`/#/employees`)
3. **File chứa giao diện:** [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart)
4. **Component sử dụng:** `AppShell`, `AppPageHeader`, `AppSearchBar`, `AppFilterPicker`, `AppButtons`, `AppConfirmDialog`
5. **Nhóm người dùng truy cập:** **Chỉ `ADMIN`**
6. **Các nút bấm:** `+ Thêm nhân viên`, lọc vai trò (`Tất cả`, `ADMIN`, `MANAGER`, `CASHIER`), nút `Sửa thông tin / Đổi mật khẩu`, nút `Khóa tài khoản` / `Mở khóa`.
7. **Các form / popup:** Hộp thoại Thêm nhân viên mới (`Họ tên`, `Email`, `Số điện thoại`, `Mật khẩu >= 8 ký tự`, `Vai trò`); Hộp thoại Cập nhật nhân viên; Hộp thoại xác nhận Khóa/Mở khóa tài khoản.
8. **Thành phần dữ liệu:** Thống kê tổng nhân sự/đang hoạt động, bảng/thẻ danh sách nhân viên kèm vai trò và trạng thái hoạt động.
9. **API liên quan:** `GET /employees`, `POST /employees`, `PUT /employees/<id>`
10. **Trạng thái hoàn thiện:** **`IMPLEMENTED`**

---

### AD-P08 — Trang Phân Quyền Theo Vai Trò (`RolesPage`)
1. **Tên trang:** Phân Quyền (Vai Trò)
2. **URL / Route:** `/roles` (`/#/roles`)
3. **File chứa giao diện:** [roles_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/roles_page.dart)
4. **Component sử dụng:** `AppShell`, `AppPageHeader`, `AppSearchBar`, `Switch` bật/tắt quyền
5. **Nhóm người dùng truy cập:** **Chỉ `ADMIN`**
6. **Các nút bấm / form / popup:** Chọn vai trò (`ADMIN`, `MANAGER`, `CASHIER` hoặc tạo/xóa vai trò mới), ô tìm kiếm tên quyền, công tắc `Switch` bật/tắt từng quyền trong 44 mã quyền (vai trò `ADMIN` khóa cố định `44/44`).
7. **API liên quan:** `GET /permissions`, `PUT /permissions/<role>/<permission>`, `POST/PUT/DELETE /roles`
8. **Trạng thái hoàn thiện:** **`IMPLEMENTED`** *(lưu ý vai trò thứ 4 tạo mới chưa gán được ở `/employees`)*

---

### AD-P09 — Trang Thùng Rác Lý Do Xóa/Trả (`VoidReasonsPage`)
1. **Tên trang:** Lý Do Xóa/Trả (Thùng Rác Xóa Mềm)
2. **URL / Route:** `/void-reasons` (`/#/void-reasons`)
3. **File chứa giao diện:** [void_reasons_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/void_reasons_page.dart)
4. **Component sử dụng:** `AppShell`, `AppPageHeader`, `AppSearchBar`, `AppFilterPicker`, `AppStates`
5. **Nhóm người dùng truy cập:** `ADMIN`, `MANAGER` (`void-reasons.read` / `void-reasons.write`)
6. **Các nút bấm / form / popup:** Ô tìm kiếm bản ghi đã xóa, dropdown lọc theo phân hệ (12 phân hệ gốc), phân trang, nút `Hoàn lại` (khôi phục ngay), nút `Xóa luôn` (gọi API kiểm tra dữ liệu liên kết rồi mở `AlertDialog` liệt kê chi tiết các hóa đơn/bản ghi đang tham chiếu trước khi xác nhận `Xóa` hoặc `Hủy`).
7. **API liên quan:** `GET /void-reasons`, `GET /void-reasons/<id>/relations`, `POST /void-reasons/<id>/restore`, `DELETE /void-reasons/<id>`, `WS /ws`
8. **Trạng thái hoàn thiện:** **`IMPLEMENTED`** *(bộ lọc dropdown thiếu 3 mục mới `events`, `reviews`, `contacts`)*

---

### AD-P10 — Trang Cấu Hình Cửa Hàng (`StoreSettingsPage`)
1. **Tên trang:** Cấu Hình Cửa Hàng
2. **URL / Route:** `/store-settings` (`/#/store-settings`)
3. **File chứa giao diện:** [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart)
4. **Component sử dụng:** `AppShell`, `StoreSettingsPage`
5. **Nhóm người dùng truy cập:** `ADMIN` (đọc/ghi), `MANAGER` (mặc định chỉ `settings.read`)
6. **Các nút bấm / form:** Công tắc `Switch` Trạng thái nhận khách (`Đang mở cửa` / `Tạm nghỉ`), 7 ô `TextFormField` (`store_name`, `address`, `phone`, `email`, `tax_code`, `currency`, `receipt_footer`), khung xem trước mẫu chân hóa đơn, nút `Tải lại` và `Lưu cấu hình`.
7. **API liên quan:** `GET /settings`, `PUT /settings`
8. **Trạng thái hoàn thiện:** **`PARTIAL / LỖI RUNTIME HTTP 500 KHI TẢI`** *(Xem chi tiết `UI-BUG-01` trong `UI_AUDIT_REPORT.md`: `GET /settings` đang ném lỗi `HTTP 500` do `jsonEncode` gặp kiểu `Blob` của MySQL `TEXT`)*

---

### AD-P11 — Trang Sao Lưu & Khôi Phục (`BackupPage`)
1. **Tên trang:** Sao Lưu / Khôi Phục Dữ Liệu
2. **URL / Route:** `/backup` (`/#/backup`)
3. **File chứa giao diện:** [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart)
4. **Component sử dụng:** `AppShell`, `ConfirmDialog`
5. **Nhóm người dùng truy cập:** **Chỉ `ADMIN`**
6. **Các nút bấm / popup:** Nút `Tạo bản sao lưu mới`, nút `Làm mới`, nút `Khôi phục` trên từng dòng file `.sql` (mở hộp thoại cảnh báo xác nhận ghi đè dữ liệu).
7. **Thành phần dữ liệu:** Danh sách các tệp `restaurant_*.sql` kèm dung lượng, nhãn `Mới nhất` và thời gian tạo.
8. **API liên quan:** `GET /backups`, `POST /backups`, `POST /backups/restore`
9. **Trạng thái hoàn thiện:** **`IMPLEMENTED`** *(thao tác `restore` giữ `NOT VERIFIED` trên DB sống để bảo toàn dữ liệu Audit)*

---

### AD-P12 → AD-P30 — 19 Trang Danh Mục & Báo Cáo Dùng Chung Engine `CrudPage`
- **File chứa giao diện dùng chung:** [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) (`2.822` dòng) kết hợp cấu hình tại [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart).
- **Component sử dụng:** `AppShell`, `AppPageHeader`, `AppSearchBar`, `AppActionBar`, `DateRangeBar` (cho các trang báo cáo), `LookupDropdown` (khóa ngoại), `LocalImagePicker` (upload/dán link/chọn ảnh mẫu cho cột `image_url`), hộp thoại nhập **Lý do xóa** bắt buộc khi xóa mềm, phân trang `15 dòng/trang`.

| Mã Trang | Tên Trang | Route (`/#/...`) | API Liên Quan | Quyền Truy Cập | Các Nút / Form / Popup Đặc Thù | Trạng Thái Kiểm Toán Thực Tế |
|---|---|---|---|---|---|---|
| `AD-P12` | Quản lý bàn | `/tables` | `CRUD /tables` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Bộ lọc trạng thái bàn; Form chọn Khu vực (`LookupDropdown`), Tên bàn, Số ghế, Trạng thái | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P13` | Khu vực | `/areas` | `CRUD /areas` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form Tên khu vực, Mô tả; Hộp thoại lý do xóa | **`PARTIAL`** (Thiếu cột `ambiance_tag`/`image_url` trên UI; nút Xóa hơi lẹm mép phải ở `1440px`) |
| `AD-P14` | Đơn bán *(Tra cứu đơn)* | `/orders` | `GET /reports/orders` | `ADMIN`, `MANAGER`, `CASHIER` (`orders.read`) | Chế độ chỉ đọc (`readOnly`), thanh lọc `DateRangeBar`, tìm mã đơn, phân trang (`27` đơn) | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P15` | Lịch sử thanh toán | `/payments` | `GET /reports/payments` | `ADMIN`, `MANAGER`, `CASHIER` (`payments.read`) | Chế độ chỉ đọc, thanh lọc `DateRangeBar`, đối soát hình thức thu & số tiền | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P16` | Mặt hàng | `/products` | `CRUD /products`, `POST /uploads/image` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form 11 trường + bộ chọn ảnh từ máy/ảnh mẫu/dán URL, giá bán, giá vốn, tồn kho, cờ Mở bán & Món nổi bật | **`IMPLEMENTED`** *(Bảng 12 cột rộng cần cuộn ngang để thấy cột `Thao tác`)* |
| `AD-P17` | Nhóm hàng | `/categories` | `CRUD /categories` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Hiển thị cây Cha › Con, Form chọn Phân loại (`Đồ ăn`/`Đồ uống`/`Khác`), Nhóm cha, Mức thuế | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P18` | Loại thuế | `/tax-rates` | `CRUD /tax-rates` | `ADMIN`, `MANAGER` | Form Tên mức thuế, Thuế suất (`0–100%`), Trạng thái | **`IMPLEMENTED`** |
| `AD-P19` | Gia vị | `/spices` | `CRUD /spices` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form Tên gia vị, Phụ thu (`extra_price`), Trạng thái | **`IMPLEMENTED`** *(danh mục độc lập)* |
| `AD-P20` | Ghi chú món ăn | `/item-notes` | `CRUD /item-notes` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form tích hợp **10 chip gợi ý nhanh F&B**, chọn phạm vi áp dụng (`ALL`/`FOOD`/`DRINK`) & Nhóm hàng riêng | **`IMPLEMENTED`** |
| `AD-P21` | Giờ vàng | `/happy-hours` | `CRUD /happy-hours` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form bộ chọn đồng hồ `TimePicker` bắt đầu/kết thúc, 7 nút thứ `T2..CN`, mức giảm `%` | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P22` | Khách hàng | `/customers` | `CRUD /customers` | `ADMIN`, `MANAGER`, `CASHIER` (cả đọc & ghi) | Form Họ tên, Số điện thoại, Email | **`IMPLEMENTED`** |
| `AD-P23` | Mã giảm giá | `/coupons` | `CRUD /coupons` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form Mã ưu đãi, Kiểu giảm (`%` / `Tiền mặt`), Mức giảm, Đơn tối thiểu, bộ chọn lịch `DatePicker` ngày bắt đầu/hết hạn, Giới hạn lượt | **`IMPLEMENTED`** *(cột `Thao tác` hơi sát mép phải ở `1440px`)* |
| `AD-P24` | Ưu đãi & Sự kiện | `/events` | `CRUD /events` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form Tiêu đề, Nhãn nổi bật, Thời gian, Hình ảnh (upload/URL), Mô tả, Trạng thái hiển thị | **`IMPLEMENTED`** *(cần cuộn ngang để thấy cột `Thao tác`)* |
| `AD-P25` | Đánh giá khách hàng | `/reviews` | `CRUD /reviews` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form Tên thực khách, Danh xưng, Số sao, Món yêu thích, Nội dung, Duyệt hiển thị | **`IMPLEMENTED`** *(cần cuộn ngang để thấy cột `Thao tác`)* |
| `AD-P26` | Hộp thư liên hệ | `/contacts` | `CRUD /contacts` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Xem tin nhắn khách gửi từ Website; Form cập nhật Trạng thái & Ghi chú xử lý | **`PARTIAL`** *(Xem `UI-BUG-02`: xung đột validate cột `status` với trạng thái Bàn & thừa nút `Thêm mới`)* |
| `AD-P27` | Tổng kết theo khoảng | `/range` | `GET /reports/range` | `ADMIN`, `MANAGER` (`range.read`) | Chế độ chỉ đọc, thanh lọc `DateRangeBar`, tổng hợp Ngày – Số đơn – Doanh thu | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P28` | Tổng kết tháng | `/monthly` | `GET /reports/monthly` | `ADMIN`, `MANAGER` (`monthly.read`) | Chế độ chỉ đọc, bộ chọn Năm báo cáo, tổng hợp Tháng – Số đơn – Doanh thu | **`IMPLEMENTED`** (`HTTP 200`, hiển thị sạch) |
| `AD-P29` | Hình thức thanh toán | `/payment-methods` | `CRUD /payment-methods` | `ADMIN`, `MANAGER` (ghi); `CASHIER` (chỉ xem) | Form Tên hình thức thanh toán, Trạng thái | **`IMPLEMENTED`** |
| `AD-P30` | Thiết bị | `/devices` | `CRUD /devices` | `ADMIN`, `MANAGER` | Form Tên thiết bị, Loại thiết bị, Địa chỉ IPv4/Host, Trạng thái | **`IMPLEMENTED`** |

---

## 4. Các Trang Ẩn / Không Còn Đường Dẫn Trên Menu Đã Phát Hiện Trong Dự Án

Tuân thủ quy tắc *"Không được bỏ qua trang chỉ vì không có đường dẫn trực tiếp trên menu"*, kiểm toán trực tiếp thư mục `myapp/frontend/lib/pages/` phát hiện **2 trang lớn đã bị ngắt khỏi bộ định tuyến `GoRouter`** sau khi tách kiến trúc 2 Frontend:

| Mã Trang | Tên Trang & File | Quy Mô | Các Thành Phần Bên Trong | Hiện Trạng & Tác Động |
|---|---|---|---|---|
| **AD-P31** | **Cổng Chào Thông Minh Cũ (`LandingPage`)** — [landing_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/landing_page.dart) | `2.420` dòng | Hiển thị thông tin quán, số bàn trống, món gợi ý còn kho hoặc sơ đồ bàn trực tiếp, nút vào `/customer` và `/login` | **Dead / Unrouted Page:** Không còn xuất hiện trong [main.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/main.dart); mọi truy cập `/` trên `:8083` hiện redirect thẳng về `/login` hoặc `/dashboard`. |
| **AD-P32** | **Thực Đơn & Đặt Món Tại Bàn Cũ (`CustomerHomePage`)** — [customer_home_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/customer_home_page.dart) | `2.585` dòng | Chọn bàn đang ngồi, tìm/lọc món 2 cấp, dialog chi tiết món, chọn ghi chú khẩu vị, áp mã giảm giá, gửi đơn `POST /public/orders` và theo dõi đơn `KH-xxxx` | **Dead / Unrouted Page:** Đã được thay thế hoàn toàn bởi ứng dụng độc lập `myapp/customer-web` (`:8084`). Hiện file này chỉ còn được import trực tiếp bởi 2 file kiểm thử widget cũ ([widget_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/widget_test.dart), [responsive_audit_test.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/test/responsive_audit_test.dart)). |


---

<!-- Nguồn thành phần 2/3: UI_AUDIT_REPORT.md -->

# UI AUDIT REPORT — BÁO CÁO KIỂM TOÁN GIAO DIỆN & TRẢI NGHIỆM THỰC TẾ (AUDIT GIAI ĐOẠN 3)

- **Phương pháp kiểm toán:** Kết hợp **đọc trực tiếp 100% mã nguồn giao diện** với **mở trình duyệt kiểm tra thực tế ở chế độ Read-Only** trên cả 2 ứng dụng đang chạy:
  - **Customer Website (`http://localhost:8084`):** Kiểm tra toàn bộ trang & ngăn kéo trên Desktop (`1440x900`) và Mobile (`390x844`).
  - **Admin & POS Dashboard (`http://localhost:8083`):** Kiểm tra cơ chế redirect đăng xuất, đăng nhập tài khoản `ADMIN` và mở trực tiếp 21 route trên Desktop (`1440x900`), cùng kiểm tra Responsive trên Tablet (`960x800`) và Mobile (`390x844`).

---

## 1. Tổng Hợp Kết Quả Chạy Thực Tế Trên Trình Duyệt

| Tiêu chí đo kiểm trực tiếp | APP-01: Customer Website (`:8084`) | APP-02: Admin & POS Dashboard (`:8083`) |
|---|---|---|
| **Lỗi JavaScript Console** | **`0` lỗi** trên toàn bộ 6 route & 2 drawers | **`0` lỗi** JS/Canvas trên toàn bộ 21 route |
| **Lỗi HTTP API khi mở trang** | **`0` lỗi** (100% API `/api/public/*` trả `HTTP 200`) | **`20/21` route trả `HTTP 200`**; **`1` route (`/#/store-settings`) bị lỗi `HTTP 500`** |
| **Tràn khung ngang (Horizontal Overflow)** | **`0` trang bị tràn** (`383px` gọn trong khung Mobile `390px`) | **`0` tràn khung tổng thể** trên Mobile `390x844` & Tablet `960x800`; có **6 bảng dữ liệu nhiều cột bị che khuất cột `Thao tác` ở mép phải** trên Desktop `1440x900` |
| **Chuyển hướng bảo mật Route** | Route lạ `/unknown-route` tự quay về `/` (`PASS`) | `/`, `/register`, `/customer` khi chưa đăng nhập đều tự chuyển về `/#/login` (`PASS`) |

---

## 2. Chi Tiết Các Vấn Đề Giao Diện & Runtime Phát Hiện (Có Bằng Chứng Đầy Đủ)

### 🔴 [UI-BUG-01] Trang Cấu Hình Cửa Hàng (`/#/store-settings`) sập tải dữ liệu với lỗi `HTTP 500` và để trống toàn bộ biểu mẫu
- **Mức độ nghiêm trọng:** **High / Critical cho phân hệ Cấu hình**
- **Hiện tượng trên giao diện thực tế:**
  1. Đăng nhập tài khoản `ADMIN` tại `http://localhost:8083/#/login`, sau đó mở trang **Cấu hình cửa hàng** (`http://localhost:8083/#/store-settings`).
  2. Màn hình bật thông báo đỏ dưới đáy: *`"Máy chủ trả lỗi HTTP 500: Internal Server Error"`*; toàn bộ các ô *Tên nhà hàng, Địa chỉ, Số điện thoại, Email, Mã số thuế, Lời cảm ơn* đều bị rỗng (chỉ còn giá trị mặc định `"VND"`), và thanh lỗi đỏ này tiếp tục hiển thị chồng sang trang kế tiếp khi chuyển nhanh qua `/#/backup`.
- **Bằng chứng Log & Vị trí mã nguồn gây lỗi:**
  - Trích xuất trực tiếp từ `docker logs restaurant_backend`:
    ```text
    Converting object to an encodable object failed: Instance of 'Blob'
    dart:convert             jsonEncode
    bin/server.dart 427:13   js
    bin/server.dart 4583:12  main.<fn>
    ```
  - Tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4571-L4583), endpoint `GET /settings` truy vấn `SELECT setting_key, setting_value FROM store_settings` (trong đó `setting_value` có kiểu MySQL `TEXT`, được driver `mysql1` trả về dưới dạng đối tượng `Blob` khi chứa chuỗi tiếng Việt có dấu dài như `tagline` và `opening_hours`) rồi truyền thẳng `map` vào `js(200, map)` **mà không gọi `toJson(map)` hoặc `.toString()`** (khác với `GET /public/store` ở dòng `5046` có gọi `.toString()`).

---

### 🟠 [UI-BUG-02] Hộp thoại Chỉnh sửa trên trang Hộp thư Liên hệ (`/#/contacts`) bị khóa bởi danh sách trạng thái của Bàn ăn & hiển thị thừa nút `Thêm mới`
- **Mức độ nghiêm trọng:** **High (Chặn thao tác cập nhật trạng thái liên hệ trên UI Admin)**
- **Bằng chứng mã nguồn:**
  1. Tại [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L194-L202), trang `Hộp thư liên hệ` (`/contacts`) cấu hình cột `Col('status', 'Trạng thái')` cho phép chỉnh sửa (`editable: true`).
  2. Tuy nhiên trong engine dùng chung [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L115-L120) và hàm kiểm tra form (`#L621-L625`), khóa `'status'` trong `_enumValues` bị gán cứng toàn cục thành `{'AVAILABLE', 'OCCUPIED', 'RESERVED', 'DISABLED'}` (trạng thái của Bàn ăn), trong khi bảng `contact_messages` trong MySQL yêu cầu `ENUM('NEW', 'READ', 'REPLIED', 'ARCHIVED')`.
  3. Ngoài ra, vì 2 cột `status` và `admin_reply_note` có `editable: true` nên thuộc tính `readOnly` của `CrudPage` (`#L58-L59`) bằng `false`, khiến góc trên bên phải trang `Hộp thư liên hệ` vẫn hiện nút `+ Thêm mới`, nhưng khi bấm mở form tạo mới thì các trường bắt buộc của Backend (`full_name`, `email`, `message`) lại không xuất hiện trên form vì bị đặt `editable: false`!

---

### 🟡 [UI-BUG-03] Cột `Thao tác` (Sửa / Xóa) bị khuất ngoài mép phải vùng nhìn trên 6 trang bảng dữ liệu rộng ở màn hình Desktop chuẩn `1440x900`
- **Mức độ nghiêm trọng:** **Medium (Ảnh hưởng khả năng nhìn thấy ngay nút thao tác trên Desktop)**
- **Bằng chứng kiểm tra trực tiếp trên `http://localhost:8083` (`1440x900`):**
  - Khi mở thực tế các trang có nhiều cột hoặc chứa văn bản mô tả dài gồm:
    1. `/#/products` (*Mặt hàng* — 12 cột dữ liệu + cột *Thao tác*)
    2. `/#/events` (*Ưu đãi & Sự kiện* — chuỗi mô tả & URL hình ảnh dài)
    3. `/#/reviews` (*Đánh giá khách hàng* — chuỗi nội dung đánh giá dài)
    4. `/#/contacts` (*Hộp thư liên hệ* — chuỗi nội dung tin nhắn dài)
    5. `/#/coupons` (*Mã giảm giá* — 10 cột, nút Xóa bị lẹm sát mép phải)
    6. `/#/areas` (*Khu vực* — chuỗi mô tả dài đẩy nút Xóa lẹm một phần ở mép phải)
  - Bảng `DataTable` trong [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) đặt trong khung cuộn ngang nhưng không giới hạn `maxWidth` trên các ô văn bản dài (`description`, `content`, `message`, `image_url`) và không ghim cố định cột `Thao tác` ở mép phải kèm thanh cuộn ngang hiển thị sẵn (`thumbVisibility: true`), khiến người dùng trên chuột không có trackpad ngang dễ tưởng trang bị mất nút Sửa/Xóa.

---

### 🟡 [UI-BUG-04] Thiếu ô chỉnh sửa một số trường thương hiệu mới trên Admin UI & chưa đồng bộ ẩn nút Ghi theo quyền RBAC động
- **Mức độ nghiêm trọng:** **Medium**
- **Chi tiết & Vị trí code:**
  1. **Thiếu trường trên UI:** [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart#L20-L28) chưa có ô nhập cho `tagline` và `opening_hours`; cấu hình `/areas` tại [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L55-L59) chưa có cột `ambiance_tag` và `image_url`; bộ lọc phân hệ trên [void_reasons_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/void_reasons_page.dart#L27-L45) chưa thêm 3 mục `events`, `reviews`, `contacts`.
  2. **Chưa ẩn nút Ghi theo quyền:** `StoreSettingsPage` vẫn mở nút *Lưu* cho tài khoản `MANAGER` (mặc định chỉ có `settings.read`), và [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart) chưa kiểm tra `AuthStore.canWriteEndpointSync` để ẩn các nút tạo/duyệt/hủy nếu quyền `reservations.write` bị tắt.

---

### 🔵 [UI-BUG-05] Một số điểm chi tiết trải nghiệm nhỏ trên Customer Website (`http://localhost:8084`) và Flutter Web Shell
- **Mức độ nghiêm trọng:** **Low (Polish / UX)**
- **Chi tiết bằng chứng thực tế:**
  1. **Nhãn `CustomCursor` giữ vị trí cuối khi mở Drawer hoặc chuyển sang khung giả lập Mobile:** Trong [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx#L39-L64), khi người dùng bấm nút `Khay món` (có thuộc tính `data-cursor="Giỏ món"`), vòng con trỏ mang chữ `"GIỎ MÓN"` vẫn giữ nguyên tại tọa độ vừa bấm ở góc trên bên phải (nơi ngăn kéo `CartDrawer` vừa trượt ra) cho tới khi chuột di chuyển sang vị trí mới.
  2. **Dữ liệu thử nghiệm cũ hiển thị ở cuối thanh danh mục `/menu`:** Hai nhóm hàng thử nghiệm cũ trong DB (`"Trái cây › Táo"`, `"Trái cây › bơ"` chữ thường) vẫn đang có `is_active = 1` nên xuất hiện ở cuối dải tab ngang của trang Thực đơn `/menu`.
  3. **SnackBar trên Admin Dashboard giữ trạng thái toàn cục khi đổi trang:** Vì `ScaffoldMessenger` nằm ở cấp `MaterialApp.router`, khi một trang như `/store-settings` bắn `SnackBar` lỗi rồi người dùng bấm ngay sang `/backup`, thanh `SnackBar` cũ vẫn nằm lại vài giây trên trang mới trước khi tự tắt.


---

<!-- Nguồn thành phần 3/3: COMPONENT_INVENTORY.md -->

# COMPONENT INVENTORY — KIỂM KÊ TOÀN BỘ COMPONENT & WIDGET (AUDIT GIAI ĐOẠN 3)

---

## 1. Hệ Thống Component Trên APP-01: Customer Website (`myapp/customer-web/src/`)

Toàn bộ **14 UI/Motion Components** và **3 Context Providers** trong `myapp/customer-web/src/` đều đang được sử dụng thực tế (`0` component thừa/chết):

| Nhóm | Tên Component | File Mã Nguồn | Nơi Sử Dụng | Vai Trò, Props Chính & Đánh Giá Tái Sử Dụng |
|---|---|---|---|---|
| **Context** | `ToastProvider` / `useToast` | [ToastContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/ToastContext.tsx) | Toàn ứng dụng (`main.tsx`) | Quản lý hàng đợi tối đa 4 thông báo nổi (`success`, `error`, `info`), tự đóng sau `4.8s`. |
| **Context** | `StoreProvider` / `useStore` | [StoreContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/StoreContext.tsx) | Toàn ứng dụng (`main.tsx`) | Hydrate dữ liệu từ `/public/showcase`, `/public/menu`, `/public/tables`, quản lý state `activeDishId` và lắng nghe kênh WebSocket `/public/ws`. |
| **Context** | `CartProvider` / `useCart` | [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx) | Toàn ứng dụng (`main.tsx`) | Lưu giỏ món vào `sessionStorage`, kiểm soát trần `stock_quantity`, tính `subtotal`, `taxTotal`, `evaluateDiscount(coupons)` và lưu mã `activeOrderCode` / `activeReservationCode`. |
| **Layout** | `Header` | [Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx) | `App.tsx` (mọi trang) | Thanh tiến độ cuộn `scaleX`, điều hướng Desktop 5 mục, huy hiệu mã đặt bàn/đơn món, nút mở Khay món và Fullscreen `CurtainMenu` kèm khung ảnh xem trước. |
| **Layout** | `Footer` | [Footer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Footer.tsx) | `App.tsx` (mọi trang) | Băng rôn kêu gọi đặt bàn, lưới thông tin 4 cột đồng bộ động từ `StoreContext`, watermark thương hiệu cỡ lớn và nút cuộn lên đầu trang. |
| **Layout** | `MobileBottomDock` | [MobileBottomDock.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/MobileBottomDock.tsx) | `App.tsx` (`<= 820px`) | Thanh điều hướng nhanh 5 nút dưới đáy màn hình di động, tự ẩn khi `CartDrawer` hoặc `DishDetailModal` đang mở để không che nút thanh toán. |
| **Home** | `HeroSection` | [HeroSection.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/home/HeroSection.tsx) | `HomePage.tsx` | Khung mở đầu `100svh` với Parallax nền, huy hiệu bàn trống/Giờ vàng trực tiếp, tiêu đề Split-Text, 2 nút Magnetic CTA và thẻ nổi `Chef Spotlight`. |
| **Menu / Cart** | `DishDetailModal` | [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx) | `App.tsx` (toàn cục) | Ngăn kéo xem chi tiết món ăn, chọn nhiều chip ghi chú khẩu vị, nhập yêu cầu riêng, gợi ý món kết hợp và thêm vào giỏ. |
| **Menu / Cart** | `CartDrawer` | [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx) | `App.tsx` (toàn cục) | Ngăn kéo Khay chọn món hỗ trợ chuyển đổi 2 luồng: *Đặt trước kèm bàn* và *Gọi món trực tiếp tại bàn* + theo dõi trạng thái đơn `KH-xxxx`. |
| **UI Primitive** | `MagneticButton` | [MagneticButton.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/MagneticButton.tsx) | `Header`, `Footer`, `HeroSection`, `HomePage`, `AboutPage` | Component nút bấm đa hình (`<Link>`, `<a>`, `<button>`) hỗ trợ 3 biến thể (`gold`, `wine`, `outline`), trạng thái `loading`/`disabled` và hiệu ứng hút từ tính trên Desktop. |
| **UI Primitive** | `SectionHeading` | [SectionHeading.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/SectionHeading.tsx) | Cả 5 trang (`Home`, `Menu`, `Reservation`, `About`, `Contact`) | Tiêu đề chương chuẩn hóa gồm nhãn `eyebrow`, `SplitTextHeading` (`h1`/`h2`) và đoạn dẫn `subtitle`. |
| **UI / Motion** | `Reveal`, `SplitTextHeading`, `ParallaxImage` | [Reveal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/Reveal.tsx) | Cả 5 trang & `SectionHeading` | Bộ 3 primitive hiệu ứng cuộn dùng `IntersectionObserver` (`once: true`) và `requestAnimationFrame` `translate3d`, tự tắt khi bật `prefers-reduced-motion`. |
| **Motion** | `BrandPreloader` | [BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx) | `App.tsx` | Màn hình chờ vẽ nét SVG ngọn lửa và kéo màn lên trên trong lần truy cập đầu tiên của phiên (`sessionStorage`). |
| **Motion** | `CustomCursor` | [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx) | `App.tsx` | Con trỏ chuột 2 lớp trên Desktop (`(hover: hover) and (pointer: fine)`), tự biến đổi thành viên thuốc hiển thị nhãn tiếng Việt theo thuộc tính `data-cursor`. |
| **Motion** | `PageTransitionShell` | [PageTransitionShell.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/PageTransitionShell.tsx) | `App.tsx` | Khung bọc `<Routes>` tạo hiệu ứng chuyển trang mượt và tự đưa vị trí cuộn về `(0, 0)` khi đổi đường dẫn. |
| **Motion** | `SmoothScrollAndOrb` | [SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx) | `App.tsx` | Điều tiết cuộn quán tính cho bánh xe chuột rời (tự nhường cho vùng cuộn con bên trong modal) kèm nút tròn SVG hiển thị `%` tiến độ cuộn về đầu trang. |

---

## 2. Hệ Thống Widget & Shell Trên APP-02: Admin & POS Dashboard (`myapp/frontend/lib/`)

Qua đo đếm trực tiếp toàn bộ lệnh `import` trong `myapp/frontend/lib/`, dưới đây là danh mục **18 file Shell/Widget** và trạng thái sử dụng thực tế:

| Nhóm | File Widget / Component | Số Lượt Import Trong `lib/` | Các Trang Sử Dụng | Vai Trò & Phát Hiện Kiểm Toán |
|---|---|:---:|---|---|
| **App Shell** | [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart) | `1` (`main.dart`) | Bọc toàn bộ 28 route quản trị/POS | Khung điều hướng thích ứng: Sidebar dọc `272px` + Topbar trên Desktop; `AppBar` + `Drawer` + `NavigationBar` 5 mục (tự ẩn khi bật bàn phím) trên Mobile/Tablet. |
| **Barrel UI** | [app_ui.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_ui.dart) | `8` | `AppShell`, `Dashboard`, `SaleLayout`, `Crud`, `Employees`, `Roles`, `VoidReasons`, `CustomerHome` | File gom xuất (`export`) toàn bộ 10 widget chuẩn hóa trong `widgets/common/` kèm `app_theme.dart` và `design_tokens.dart`. |
| **Common UI** | [app_buttons.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_buttons.dart) | `5` *(+ qua `app_ui.dart`)* | Toàn bộ trang dùng `app_ui.dart` | Hệ thống nút chuẩn hóa (`AppPrimaryButton`, `AppSecondaryButton`, `AppButtonStyles`) đảm bảo chiều cao chạm tối thiểu `44px`. |
| **Common UI** | [app_page_header.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_page_header.dart) | Qua `app_ui.dart` | `CrudPage`, `EmployeesPage`, `RolesPage`, `VoidReasonsPage` | Khung tiêu đề trang quản trị kèm mô tả phụ và vùng đặt nút hành động chính. |
| **Common UI** | [app_search_bar.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_search_bar.dart) | `2` *(+ qua `app_ui.dart`)* | `CrudPage`, `EmployeesPage`, `RolesPage`, `VoidReasonsPage` | Ô tìm kiếm thống nhất giao diện kèm nút xóa nhanh nội dung. |
| **Common UI** | [app_filter_picker.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_filter_picker.dart) | `2` *(+ qua `app_ui.dart`)* | `EmployeesPage`, `VoidReasonsPage`, `CrudPage` | Bộ lọc chọn trạng thái/phân hệ tự chuyển sang BottomSheet gọn gàng trên màn hình nhỏ. |
| **Common UI** | [app_action_bar.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_action_bar.dart) | Qua `app_ui.dart` | `CrudPage`, `EmployeesPage` | Thanh gom nhóm ô tìm kiếm, bộ lọc và nút công cụ chống vỡ dòng. |
| **Common UI** | [app_list_card.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_list_card.dart) | Qua `app_ui.dart` | `CrudPage`, `VoidReasonsPage`, `EmployeesPage` | Thẻ hiển thị từng bản ghi dạng danh sách dọc tối ưu cho giao diện Điện thoại (thay thế bảng ngang). |
| **Common UI** | [app_status_chip.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_status_chip.dart) | `2` *(+ qua `app_ui.dart`)* | `CrudPage`, `SaleLayoutPage`, `EmployeesPage` | Huy hiệu màu ngữ nghĩa hiển thị trạng thái bàn, đơn hàng, vai trò, kích hoạt. |
| **Common UI** | [app_states.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_states.dart) | Qua `app_ui.dart` | `Dashboard`, `CrudPage`, `VoidReasonsPage` | Các khung hiển thị chuẩn hóa cho trạng thái Đang tải (`Loading`), Trống dữ liệu (`Empty`) và Lỗi kết nối (`Error` kèm nút Thử lại). |
| **Common UI** | [app_responsive_layout.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_responsive_layout.dart) | Qua `app_ui.dart` | Các trang quản trị | Helper chia nhánh bố cục theo `AppBreakpoints` (`mobile < 680`, `tablet < 900`, `desktop >= 900`). |
| **Common UI** | [app_confirm_dialog.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_confirm_dialog.dart) | `2` *(+ qua `app_ui.dart`)* | `AppShell` (đăng xuất), `EmployeesPage` | Hộp thoại xác nhận chuẩn hóa thế hệ mới (`AppConfirmDialog.show`). |
| **Legacy Dialog** | [confirm_dialog.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/confirm_dialog.dart) | `4` | `SaleLayoutPage`, `BackupPage` (+ re-export/test) | ⚠️ **[Trùng lặp chức năng]:** Hàm `confirmAction()` cũ thực hiện cùng mục đích hộp thoại xác nhận với `AppConfirmDialog` ở trên. |
| **Data / Form** | [date_range_bar.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/date_range_bar.dart) | `2` | `DashboardPage`, `CrudPage` (`/orders`, `/payments`, `/range`) | Thanh chọn nhanh khoảng ngày báo cáo và mở lịch tùy chỉnh từ ngày – đến ngày. |
| **Data / Form** | [kpi_card.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/kpi_card.dart) | `1` | `DashboardPage` | Thẻ hiển thị chỉ số thống kê KPI kèm icon và nhãn phụ. *(Lưu ý: `ReservationsPage` tự viết hàm `_kpiChip` riêng thay vì tái sử dụng `KpiCard`)*. |
| **Data / Form** | [lookup_dropdown.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/lookup_dropdown.dart) | `1` | `CrudPage` | Dropdown tải bất đồng bộ danh sách khóa ngoại (`category_id`, `parent_id`, `area_id`, `tax_rate_id`). |
| **Data / Form** | [form_dialog.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/form_dialog.dart) | `2` | `CrudPage`, `EmployeesPage` | Khung hộp thoại biểu mẫu cuộn an toàn khi bàn phím ảo bật lên. |
| **Orphaned** | [data_table_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/data_table_page.dart) | **`0`** | **Không có bất kỳ file nào sử dụng** | ⚠️ **[Dead Widget — `419` dòng]:** Khung bảng dữ liệu phiên bản cũ đã bị thay thế hoàn toàn bởi logic bên trong `CrudPage`, hiện bị bỏ quên không còn nơi nào import. |


---
