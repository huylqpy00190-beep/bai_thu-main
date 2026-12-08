# 02_BUSINESS_REQUIREMENTS — PHÂN TÍCH YÊU CẦU NGHIỆP VỤ, MA TRẬN CHỨC NĂNG & PHÂN QUYỀN (GIAI ĐOẠN 2)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 2. **Ghi chú đối chiếu liên giai đoạn (`DISC-02`):** Danh sách định danh chi tiết từ `F-01` đến `F-53` gồm chính xác **`53` chức năng** (`48` chức năng thuộc phạm vi kiến trúc hiện tại + `5` chức năng mở rộng POS tương lai `F-27..F-31`); trạng thái kiểm thử runtime sống cuối cùng của từng mã `F-01..F-53` sau 11 giai đoạn được cập nhật chuẩn hóa tại [12_FINAL_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/12_FINAL_AUDIT.md).

---

<!-- Nguồn thành phần 1/4: BUSINESS_REQUIREMENTS.md -->

# BUSINESS REQUIREMENTS — PHÂN TÍCH YÊU CẦU NGHIỆP VỤ HỆ THỐNG (AUDIT GIAI ĐOẠN 2)

- **Dự án:** Hệ thống Quản lý & Trải nghiệm Nhà hàng Cao cấp (**Restaurant Management System & POS**)
- **Cơ sở xác định yêu cầu:** Đặc tả kiến trúc & chức năng gốc của dự án kết hợp tài liệu vận hành [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md) và cấu trúc mã nguồn đã khảo sát tại Giai đoạn 1. *(Tuyệt đối không tự ý bổ sung yêu cầu ngoài phạm vi xác định).*

---

## 1. Mục Đích Của Hệ Thống & Từng Ứng Dụng

Hệ thống được xây dựng nhằm số hóa khép kín hoạt động **trải nghiệm thương hiệu – đặt bàn – gọi món – vận hành POS – quản trị báo cáo** của một nhà hàng cao cấp thông qua kiến trúc **2 Frontend độc lập + 1 Backend API dùng chung + 1 CSDL MySQL 8.4**:

1. **Customer Website (`myapp/customer-web` — Cổng `:8084`):**
   - Đại diện hình ảnh thương hiệu Fine Dining cao cấp với bố cục Editorial hiện đại, hệ thống hiệu ứng chuyển động mượt mà và tối ưu SEO/Responsive.
   - Phục vụ thực khách xem thông tin nhà hàng, khám phá/tìm kiếm/lọc thực đơn theo thời gian thực, tùy chỉnh ghi chú khẩu vị, đặt bàn trực tuyến theo khung giờ còn chỗ, đặt món chuẩn bị trước hoặc gọi món trực tiếp tại bàn, và gửi yêu cầu liên hệ/đặt tiệc riêng.
2. **Admin & POS Dashboard (`myapp/frontend` — Cổng `:8083`):**
   - Không gian làm việc nội bộ có xác thực và phân quyền dành cho Quản trị viên, Quản lý và Nhân viên/Thu ngân.
   - Xử lý toàn bộ nghiệp vụ điều hành: tiếp nhận & xếp lịch đặt bàn, chuyển khách đặt bàn sang bàn phục vụ POS, bán hàng & thanh toán tại quầy, quản lý thực đơn/tồn kho/thuế/khuyến mãi, quản lý khu vực & sơ đồ bàn, lưu trữ hồ sơ khách hàng, kiểm duyệt sự kiện/đánh giá/liên hệ, xử lý thùng rác xóa mềm, sao lưu CSDL và theo dõi báo cáo doanh thu.
3. **Shared Backend API (`myapp/backend` — Cổng `:8082`) & MySQL (`:3308`):**
   - Đóng vai trò cổng kiểm soát nghiệp vụ và bảo mật duy nhất (hai Frontend tuyệt đối không truy cập MySQL trực tiếp).
   - Đảm bảo tính toàn vẹn giao dịch ACID (chống đặt trùng bàn, chống bán lố tồn kho khả dụng, tính chuẩn thuế VAT & khuyến mãi), kiểm soát phân quyền RBAC và đồng bộ trạng thái tức thì qua WebSocket, sẵn sàng nền tảng mở rộng hệ thống POS quy mô lớn.

---

## 2. Tổng Quan 6 Nhóm Người Dùng Trong Nghiệp Vụ Nhà Hàng

| Nhóm người dùng | Hiện diện trong mã nguồn? | Ánh xạ kỹ thuật thực tế | Mục tiêu nghiệp vụ chính |
|---|---|---|---|
| **1. Customer (Thực khách)** | **Có** | Không bắt buộc đăng ký tài khoản; định danh phiên riêng tư bằng khóa `X-Client-Token` (`sessionStorage`) + SĐT đặt bàn | Khám phá không gian/thực đơn, đặt bàn trước, gọi món tại bàn, áp mã ưu đãi, tra cứu/hủy phiếu đặt bàn và gửi liên hệ. |
| **2. Admin (Quản trị viên)** | **Có** | Vai trò hệ thống `ADMIN` (`role_id = 1`) — vượt mọi kiểm tra quyền và nắm giữ độc quyền quản trị hệ thống | Toàn quyền cấu hình nhà hàng, quản lý tài khoản nhân viên, thiết lập ma trận phân quyền RBAC, sao lưu/khôi phục SQL và giám sát doanh thu. |
| **3. Manager (Quản lý cửa hàng)** | **Có** | Vai trò hệ thống `MANAGER` (`role_id = 2`) — kiểm tra quyền động qua bảng `role_permissions` (mặc định gán `43/44` quyền) | Quản lý thực đơn, giá bán, tồn kho, thuế, giờ vàng, mã giảm giá, sự kiện, đánh giá, hộp thư liên hệ, sơ đồ bàn, lịch đặt bàn, thùng rác xóa mềm và báo cáo. |
| **4. Cashier (Thu ngân / POS)** | **Có** | Vai trò hệ thống `CASHIER` (`role_id = 3`) — kiểm tra quyền động qua `role_permissions` (mặc định gán `21/44` quyền) | Vận hành màn hình Bán POS, tiếp nhận đơn khách từ bàn, cộng dồn món gọi thêm, áp mã giảm giá, thu tiền thanh toán và giải phóng bàn. |
| **5. Staff (Nhân viên Lễ tân / Phục vụ)** | **Gộp chung vai trò / Hỗ trợ một phần** | Chưa tách mã vai trò `STAFF` mặc định trong `seed()`; nghiệp vụ Lễ tân & Phục vụ hiện được gán trực tiếp vào vai trò `CASHIER` (`reservations.read/write`, `layout.read`, `orders.read/checkout`) | Tiếp nhận & duyệt lịch đặt bàn trực tuyến, xếp bàn, đón khách vào bàn mở đơn POS và ghi nhận món gọi tại bàn. |
| **6. Kitchen Staff (Nhân viên Bếp / KDS)** | **Chưa triển khai (Chỉ có cột ENUM dự phòng trong DB)** | Chưa có vai trò `KITCHEN`, chưa có màn hình bếp (KDS); CSDL mới dự phòng sẵn `orders.status` (`CONFIRMED`, `PREPARING`, `SERVED`) và `order_items.status` | Nhận món cần chế biến kèm ghi chú khẩu vị thông qua thông tin đơn trên POS *(màn hình KDS chuyên biệt thuộc định hướng mở rộng POS tương lai)*. |

---

## 3. Các Module Nghiệp Vụ & Chức Năng Cần Có Trong Từng Module

### Module 1: Trải Nghiệm Thương Hiệu & Nội Dung Website Khách Hàng (`MOD-BRAND`)
- Hiển thị Trang chủ cao cấp với Hero toàn màn hình, trạng thái mở cửa & số bàn trống trực tiếp, giới thiệu triết lý, món ăn nổi bật, câu chuyện thương hiệu, không gian nhà hàng theo khu vực, đánh giá thực khách, ưu đãi/sự kiện và chân trang kiến trúc.
- Hiển thị Trang giới thiệu (lịch sử nhà hàng, đội ngũ đầu bếp, triết lý ẩm thực, không gian).
- Hiển thị Trang liên hệ (địa chỉ, bản đồ, hotline, email, giờ mở cửa) và xử lý gửi Form liên hệ có kiểm tra dữ liệu.
- Tích hợp đầy đủ 13 nhóm hiệu ứng chuyển động mượt mà, thích ứng Mobile và tôn trọng `prefers-reduced-motion`.

### Module 2: Thực Đơn Số, Khuyến Mãi Tự Động & Khay Chọn Món (`MOD-MENU-CART`)
- Hiển thị danh mục món ăn phân cấp 2 tầng (*Nhóm cha › Nhóm con*), tìm kiếm theo từ khóa, lọc theo nhóm món, lọc theo khoảng giá và lọc món nổi bật.
- Xem chi tiết món ăn (hình ảnh, giá bán, thời gian chuẩn bị, nhãn ẩm thực, gợi ý món thưởng thức kèm, trạng thái còn hàng/hết hàng).
- Tự động tính và hiển thị giảm giá **Giờ vàng (`Happy Hour`)** khi thời gian thực nằm trong khung giờ và thứ áp dụng.
- Chọn ghi chú khẩu vị theo phân loại Đồ ăn / Đồ uống (`item_notes`), kiểm soát số lượng đặt không vượt quá tồn kho khả dụng và tính thử Mã giảm giá (`Coupon`) + Thuế VAT ngay trong Khay món.

### Module 3: Đặt Bàn Trực Tuyến & Quản Lý Lịch Hẹn Lễ Tân (`MOD-RESERVATION`)
- Khách hàng chọn ngày, số lượng khách, khu vực không gian ưu tiên và khung giờ phục vụ còn chỗ thực tế; nhập thông tin liên hệ, dịp đặc biệt, lưu ý dị ứng và tùy chọn đính kèm món đặt trước.
- Sinh mã xác nhận đặt bàn riêng (`RSV-XXXXXX`), cho phép khách tra cứu trạng thái trực tiếp và chủ động hủy lịch khi chưa nhận bàn.
- Nhân viên/Quản lý trên Admin Dashboard xem thống kê đặt bàn, lọc theo ngày/trạng thái/từ khóa, tạo lịch đặt hộ khách gọi hotline, duyệt xác nhận & xếp bàn cụ thể, hoặc chuyển khách đến nhận bàn thẳng thành đơn mở trên POS.

### Module 4: Gọi Món Tại Bàn & Bán Hàng Thu Ngân POS (`MOD-POS-ORDER`)
- Thực khách ngồi tại bàn chọn bàn trống và gửi yêu cầu gọi món trực tiếp xuống POS, nhận mã đơn riêng tư (`KH-xxxx`) cô lập theo phiên thiết bị.
- Màn hình POS hiển thị đồng thời Sơ đồ bàn – Thực đơn – Hóa đơn (3 tab trên Mobile), tách giỏ nháp riêng cho từng bàn và tùy chỉnh bố trí nút bán nhanh (`sale_screen_layout`).
- Hỗ trợ gọi thêm món cộng dồn vào đơn đang mở của bàn, áp mã giảm giá cho đơn lẻ hoặc gộp toàn bàn, thanh toán theo nhiều phương thức (*Tiền mặt, Thẻ, Chuyển khoản, MoMo*), trừ tồn kho vật lý và tự động trả bàn về trạng thái trống.

### Module 5: Quản Trị Thực Đơn, Khu Vực, Bàn & Tiện Ích Bán Hàng (`MOD-CATALOG-FLOOR`)
- Quản trị CRUD Khu vực (`table_areas`) và Bàn ăn (`dining_tables`) kèm điều chỉnh trạng thái bàn.
- Quản trị CRUD Loại thuế (`tax_rates`), Nhóm hàng 2 tầng (`categories`), Mặt hàng (`products` kèm tải ảnh lên máy chủ & quản lý tồn kho), Gia vị (`spices`), Ghi chú món ăn (`item_notes`), Giờ vàng (`happy_hours`), Mã giảm giá (`coupons`), Hình thức thanh toán (`payment_methods`) và Thiết bị (`devices`).

### Module 6: Quản Lý Khách Hàng, Hộp Thư Liên Hệ & CMS Sự Kiện/Đánh Giá (`MOD-CRM-CMS`)
- Tự động ghi nhận/cập nhật hồ sơ Khách hàng (`customers`) theo số điện thoại khi khách đặt bàn hoặc đặt món, kết hợp quản trị CRUD danh sách khách hàng.
- Quản lý Hộp thư liên hệ (`contact_messages`), kiểm duyệt Đánh giá thực khách (`customer_reviews`) và quản trị Ưu đãi & Sự kiện (`culinary_events`).

### Module 7: Báo Cáo Doanh Thu & Tổng Quan Điều Hành (`MOD-REPORT`)
- Dashboard tổng quan hiển thị chỉ số doanh thu thuần, số đơn hoàn tất, giá trị đơn trung bình, tổng khách hàng, số đặt bàn chờ duyệt/hôm nay, biểu đồ doanh thu theo ngày và Top 5 món bán chạy theo kỳ tùy chọn.
- Hệ thống 4 báo cáo đối soát: Danh sách Đơn bán (`/orders`), Lịch sử thanh toán (`/payments`), Tổng kết doanh thu theo khoảng ngày (`/range`) và Tổng kết doanh thu theo tháng trong năm (`/monthly`).

### Module 8: Bảo Mật, Nhân Sự, Phân Quyền RBAC & An Toàn Dữ Liệu (`MOD-SEC-SYS`)
- Xác thực JWT nội bộ, khóa tự đăng ký công khai, giới hạn tần suất chống brute-force/spam (Rate Limiting), quản lý tài khoản nhân viên (tạo mới, đổi vai trò, đặt lại mật khẩu, khóa/mở khóa thu hồi quyền tức thì).
- Quản lý vai trò và bật/tắt chi tiết ma trận quyền hạn (`role_permissions`).
- Thùng rác xóa mềm kèm lý do (`deleted_records`): kiểm tra ràng buộc dữ liệu liên kết trước khi khôi phục hoặc xóa vĩnh viễn (tự gỡ khóa ngoại `SET NULL` để không làm lệch lịch sử doanh thu).
- Cấu hình thông tin cửa hàng (`store_settings`, công tắc đóng/mở nhận đơn) và Sao lưu / Khôi phục CSDL MySQL (`.sql`).

---

## 4. Sự Phụ Thuộc Lẫn Nhau Giữa Các Chức Năng (Feature Dependencies)

```mermaid
flowchart TD
    SET["Cấu hình Cửa hàng (is_open = 1)"] --> PUB_ORD["Khách Gọi Món Tại Bàn"]
    AREA["Khu vực (table_areas)"] --> TBL["Bàn ăn (dining_tables)"]
    TAX["Loại thuế (tax_rates)"] --> CAT["Nhóm hàng 2 cấp (categories)"]
    CAT --> PROD["Mặt hàng (products: stock > 0 & is_available)"]
    CAT --> NOTE["Ghi chú khẩu vị (item_notes)"]
    PROD --> HH["Giờ vàng (happy_hours)"]
    PROD --> MENU["Thực đơn Công khai & POS"]
    TBL --> AVAIL["Tính Khung Giờ Đặt Bàn Khả Dụng"]
    AVAIL --> RES["Đặt Bàn Trực Tuyến (reservations)"]
    MENU --> RES_ITEM["Đặt Món Trước (reservation_items)"]
    RES_ITEM --> RES
    RES --> SEAT["Admin Duyệt Xếp Bàn & Nhận Khách Mở POS"]
    TBL --> PUB_ORD
    MENU --> PUB_ORD
    SEAT --> POS_ORD["Đơn Hàng Mở Trên POS (orders + order_items)"]
    PUB_ORD --> POS_ORD
    CPN["Mã giảm giá (coupons)"] --> CHK["Thanh Toán Checkout (payments)"]
    PM["Hình thức thanh toán (payment_methods)"] --> CHK
    POS_ORD --> CHK
    CHK --> INV["Trừ Kho Vật Lý & Mở Trống Bàn"]
    CHK --> RPT["Dashboard KPI & 4 Báo Cáo Doanh Thu"]
```

1. **Phụ thuộc khởi tạo danh mục gốc:**
   - Phải có `table_areas` trước khi tạo `dining_tables`; phải có `dining_tables` trạng thái `AVAILABLE` thì hệ thống mới mở khung giờ đặt bàn khả dụng và cho phép khách chọn bàn gọi món.
   - Phải có `tax_rates` → `categories` (chỉ nhóm lá không có nhóm con mới được gắn mặt hàng — kiểm soát tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3245-L3259)) → `products`.
2. **Phụ thuộc tồn kho khả dụng (`Available Stock Locking`):**
   - Khả năng đặt món trên cả Customer Website lẫn POS phụ thuộc trực tiếp vào công thức: `Tồn kho khả dụng = products.stock_quantity - SUM(order_items.quantity của các đơn chưa COMPLETED/CANCELLED)`. Khi một bàn giữ các phần cuối cùng trong đơn `OPEN`, bàn khác sẽ tự động bị chặn đặt vượt số lượng còn lại.
3. **Phụ thuộc trạng thái mở cửa (`is_open`) và tài khoản nhân viên trực:**
   - `POST /public/orders` bắt buộc kiểm tra `_isStoreOpen(db) == true` **và** phải tồn tại ít nhất 1 tài khoản nhân viên đang hoạt động (`users.is_active = 1`) để gán `orders.cashier_id` tiếp nhận đơn ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5381-L5400)).
4. **Phụ thuộc chuyển tiếp Đặt bàn → POS → Báo cáo:**
   - Lịch đặt bàn (`reservations`) chỉ chuyển thành doanh thu báo cáo sau khi đi qua chuỗi: `Nhận khách → Mở POS` (`POST /reservations/<id>/seat` sinh bản ghi `orders` trạng thái `OPEN`) → `Thanh toán` (`POST /orders/<id>/checkout` hoặc `POST /tables/<id>/checkout` chuyển `orders.status = 'COMPLETED'` và sinh bản ghi `payments` trạng thái `SUCCESS`). Toàn bộ Dashboard và 4 báo cáo chỉ tính các đơn đã `COMPLETED`.


---

<!-- Nguồn thành phần 2/4: FEATURE_MATRIX.md -->

# FEATURE MATRIX — MA TRẬN ĐỐI CHIẾU CHỨC NĂNG VỚI MÃ NGUỒN THỰC TẾ (AUDIT GIAI ĐOẠN 2)

---

## 1. Quy Ước Phân Loại Trạng Thái Kiểm Toán

- **`IMPLEMENTED`**: Đã xây dựng hoàn chỉnh từ Giao diện → REST/WebSocket API → MySQL Database.
- **`PARTIAL`**: Đã có mã nguồn chạy được nhưng thiếu một phần trường/hộp thoại UI hoặc giới hạn ở một nhánh xử lý.
- **`UI ONLY`**: Hiển thị nội dung tĩnh trên giao diện Frontend, không quản trị động từ Database.
- **`NOT IMPLEMENTED`**: Có yêu cầu hoặc đã tạo khung bảng DB nhưng chưa xây dựng chức năng xử lý.
- **`NOT VERIFIED`**: Đã có mã nguồn nhưng chưa đủ điều kiện môi trường thực thi trực tiếp ở giai đoạn này.
- **`OUT OF SCOPE`**: Không thuộc phạm vi yêu cầu hiện tại (hoặc chỉ thuộc định hướng mở rộng POS tương lai).

---

## 2. Thống Kê Tổng Hợp

| Trạng thái phân loại | Số lượng chức năng | Tỷ lệ |
|---|:---:|:---:|
| **`IMPLEMENTED`** | **41** | `70.7%` |
| **`PARTIAL`** | **8** | `13.8%` |
| **`UI ONLY`** | **2** | `3.4%` |
| **`NOT IMPLEMENTED`** | **0** | `0.0%` |
| **`NOT VERIFIED`** | **2** | `3.4%` |
| **`OUT OF SCOPE`** | **5** | `8.6%` |
| **Tổng cộng *(Ghi chú hiệu đính DISC-02: tổng thực tế 53 dòng F-01..F-53 bên dưới)*** | **53** *(bảng gốc ghi nhầm 58)* | `100%` |

---

## 3. Bảng Đối Chiếu Chi Tiết Từng Module & Chức Năng

### 3.1. Module 1 — Customer Website: Thương Hiệu, Giao Diện & Hiệu Ứng (`MOD-BRAND`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-01` | Trang chủ: Hero toàn màn hình, trạng thái mở cửa & số bàn trống trực tiếp + Món tiêu điểm | **`IMPLEMENTED`** | [HeroSection.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/home/HeroSection.tsx), `GET /public/showcase` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L597-L715)) • `store_settings`, `dining_tables`, `products` |
| `F-02` | Trang chủ: Lookbook Món ăn nổi bật (`is_featured`) tương tác & thêm nhanh vào Khay món | **`IMPLEMENTED`** | [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L139-L261) • `products.is_featured` |
| `F-03` | Trang chủ: Không gian nhà hàng đồng bộ từ danh sách Khu vực thực tế kèm nút đặt khu vực | **`IMPLEMENTED`** | [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L305-L361) • `table_areas` |
| `F-04` | Trang chủ: Đánh giá khách hàng (`customer_reviews`) & Sự kiện/Ưu đãi (`culinary_events` + `coupons`) | **`IMPLEMENTED`** | [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L364-L473), `GET /public/showcase`, `/public/reviews`, `/public/events` |
| `F-05` | Trang chủ & Trang giới thiệu: Triết lý thương hiệu, Câu chuyện 3 hồi, Dòng thời gian lịch sử & Hồ sơ Đội ngũ Đầu bếp | **`UI ONLY`** | Nội dung biên tập nghệ thuật viết tĩnh trong [HomePage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/HomePage.tsx#L22-L49) và [AboutPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/AboutPage.tsx#L8-L60) (tên thương hiệu & số khu vực vẫn lấy động từ `StoreContext`). |
| `F-06` | Trang liên hệ: Địa chỉ, Hotline, Email, Giờ mở cửa động & Form gửi liên hệ lưu vào CSDL | **`IMPLEMENTED`** | [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx), `POST /public/contacts` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1002-L1069)) • `contact_messages` |
| `F-07` | Bản đồ vị trí trên Trang liên hệ kèm liên kết mở chỉ đường Google Maps | **`UI ONLY`** | Bản đồ Vector kiến trúc Quận 1 cố định tọa độ `88 Đồng Khởi` tại [ContactPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ContactPage.tsx#L139-L299); link chỉ đường Google Maps ghép động theo `store.address`. |
| `F-08` | Hệ thống 13 hiệu ứng chuyển động (Preloader, Smooth Scroll, Parallax, Reveal, Stagger, Image Hover, Split-Text, Magnetic CTA, Custom Cursor, Animated Nav, Scroll Progress, Floating, Page Transition) & `prefers-reduced-motion` | **`IMPLEMENTED`** | [BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx), [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx), [SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx), [PageTransitionShell.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/PageTransitionShell.tsx), [Reveal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/Reveal.tsx), [MagneticButton.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/ui/MagneticButton.tsx), [global.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/global.css#L502-L518) |
| `F-09` | Thiết kế Responsive Desktop/Tablet/Mobile & Thanh Mobile Concierge Dock một tay | **`IMPLEMENTED`** | [responsive.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/responsive.css), [MobileBottomDock.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/MobileBottomDock.tsx) |
| `F-10` | Tối ưu SEO (Semantic HTML5, OpenGraph, JSON-LD `Restaurant`, Dynamic Title) & Code-Splitting theo trang | **`IMPLEMENTED`** | [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L7-L39), `React.lazy` + `SeoTitleSync` tại [App.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/App.tsx#L14-L42) |

---

### 3.2. Module 2 — Thực Đơn, Khuyến Mãi & Khay Chọn Món (`MOD-MENU-CART`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-11` | Danh sách món ăn phân nhóm, tìm kiếm từ khóa, lọc theo danh mục cha-con, khoảng giá và nhãn Signature | **`IMPLEMENTED`** | [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx), `GET /public/menu` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5102-L5235)) • `categories`, `products` |
| `F-12` | Ngăn kéo Chi tiết món ăn (Dish Atelier): mô tả, thời gian chuẩn bị, tồn kho khả dụng, chọn nhiều ghi chú khẩu vị & gợi ý món kết hợp | **`IMPLEMENTED`** | [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx), `GET /public/products/<id>` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L718-L808)) • `products`, `item_notes`, `product_images` |
| `F-13` | Tự động áp dụng giảm giá Giờ vàng (`Happy Hour`) theo khung giờ và thứ trong tuần | **`IMPLEMENTED`** | `_evaluateHappyHours()` tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1720-L1850), [MenuPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/MenuPage.tsx#L103-L110), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart) • `happy_hours`, `happy_hour_products` |
| `F-14` | Chọn & kiểm tra điều kiện Mã giảm giá (`Coupon`) kèm tính thuế VAT theo nhóm hàng | **`IMPLEMENTED`** | [CartContext.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/context/CartContext.tsx#L170-L216), [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx), `_resolveCouponInTx()` tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1860-L1945) • `coupons`, `coupon_usages`, `tax_rates` |
| `F-15` | Gắn & cộng phụ thu Gia vị / Topping (`spices`, `product_spices`) khi khách hoặc POS chọn món | **`PARTIAL`** | Mới có CRUD danh mục `/spices` ([menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L114-L119)) và trả mảng `spices` trong `/public/menu`, nhưng chưa có UI gắn gia vị vào món (`product_spices`) và chưa cộng `extra_price` vào đơn. |

---

### 3.3. Module 3 — Đặt Bàn Trực Tuyến & Điều Phối Lễ Tân (`MOD-RESERVATION`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-16` | Kiểm tra khung giờ trống (`11:00–21:00`) theo ngày, số lượng khách và khu vực dựa trên sức chứa bàn thực tế | **`IMPLEMENTED`** | `_computeReservationAvailability()` tại [luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L473-L580), `GET /public/reservations/availability`, [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L82-L108) |
| `F-17` | Đặt bàn trực tuyến (kèm tùy chọn đính kèm món đặt trước), kiểm tra dữ liệu & sinh thẻ đặt bàn `RSV-XXXXXX` | **`IMPLEMENTED`** | `POST /public/reservations` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L839-L895)), [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L156-L207) • `reservations`, `reservation_items`, `customers` |
| `F-18` | Khách hàng tra cứu trạng thái đặt bàn thời gian thực & chủ động hủy lịch hẹn bảo mật bằng `client_token` / SĐT | **`IMPLEMENTED`** | `GET /public/reservations/<code>`, `POST /public/reservations/<code>/cancel` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L898-L999)), [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx#L209-L249) |
| `F-19` | Admin/Lễ tân quản lý danh sách đặt bàn, lọc trạng thái/ngày, tạo lịch đặt hộ khách & duyệt xếp bàn cụ thể | **`IMPLEMENTED`** | [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart), `GET/POST /reservations`, `PUT /reservations/<id>` |
| `F-20` | Chuyển khách đặt bàn sang bàn thực tế (`OCCUPIED`) và tự động mở đơn POS từ danh sách món đặt trước | **`IMPLEMENTED`** | `POST /reservations/<id>/seat` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1265-L1432)), `_seatGuestToPos()` tại [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart#L244-L320) |

---

### 3.4. Module 4 — Gọi Món Tại Bàn & Bán Hàng POS (`MOD-POS-ORDER`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-21` | Khách gọi món trực tiếp tại bàn trống, khóa tồn kho khả dụng (`FOR UPDATE`), sinh mã `KH-xxxx` cô lập phiên | **`IMPLEMENTED`** | [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L69-L115), `POST /public/orders` & `GET /public/orders/<id>` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5271-L5808)) |
| `F-22` | Sơ đồ bàn thời gian thực trên POS, tách giỏ hàng nháp riêng cho từng bàn & cảnh báo đơn khách mới qua WebSocket | **`IMPLEMENTED`** | [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart), [realtime_sync.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/realtime_sync.dart), `WS /ws` |
| `F-23` | Tạo đơn POS mới & cộng dồn món gọi thêm vào đơn `OPEN` hiện hữu của bàn (không sinh đơn trùng) | **`IMPLEMENTED`** | `POST /orders` (`allowMerge` tại [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2721-L2839)) |
| `F-24` | Thanh toán nguyên tử từng đơn hoặc gộp toàn bộ đơn mở của bàn (kèm phân bổ Coupon, trừ kho vật lý & giải phóng bàn) | **`IMPLEMENTED`** | `POST /orders/<id>/checkout`, `POST /tables/<id>/checkout` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2980-L3140)), `Api.checkoutTable()` |
| `F-25` | Tùy chỉnh bố trí nút bán nhanh & màu sắc nhận diện món trên màn hình POS | **`IMPLEMENTED`** | `CRUD /layout`, `PUT /layout/reorder` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3263-L3330)), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart) • `sale_screen_layout` |
| `F-26` | Mở ca / Đóng ca làm việc & đối soát tiền mặt đầu ca – cuối ca (`work_sessions`) | **`PARTIAL`** | Backend đã cài đặt đầy đủ `GET /sessions/current`, `POST /sessions/open`, `POST /sessions/close` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2227-L2330) — đã test trong `p0_critical_test.dart`), nhưng Frontend POS chưa xây dựng giao diện Mở/Chốt ca. |
| `F-27` | Màn hình Bếp (KDS) chuyển trạng thái chế biến từng món (`NEW → PREPARING → SERVED`) | **`OUT OF SCOPE`** | Thuộc định hướng mở rộng POS tương lai (mới có cột `ENUM` dự phòng trong bảng `orders` và `order_items`). |
| `F-28` | Hủy từng dòng món đã báo bếp (`order_item_voids`) & Hoàn tiền hóa đơn đã thanh toán (`refunds`) | **`OUT OF SCOPE`** | Thuộc định hướng mở rộng POS tương lai (mới tạo sẵn bảng `order_item_voids` và `refunds` trong MySQL). |
| `F-29` | In hóa đơn ra máy in nhiệt vật lý (ESC/POS qua mạng LAN/Bluetooth) | **`OUT OF SCOPE`** | Mục `/devices` mới lưu danh mục tên/IP thiết bị vào bảng `devices`, chưa thuộc phạm vi kết nối phần cứng hiện tại. |
| `F-30` | Thanh toán trực tuyến qua cổng ngân hàng/ví điện tử tự động (VNPay, Stripe, MoMo Webhook) | **`OUT OF SCOPE`** | Hệ thống ghi nhận hình thức thanh toán tại quầy POS (`payment_methods`), không yêu cầu tích hợp cổng thanh toán online cho khách. |
| `F-31` | Đặt món giao hàng tận nơi & theo dõi tài xế vận chuyển (Delivery Tracking) | **`OUT OF SCOPE`** | Đề bài xác định phạm vi là trải nghiệm nhà hàng tại chỗ (Đặt bàn & Đặt món tại nhà hàng / POS). |

---

### 3.5. Module 5 — Quản Trị Danh Mục Hàng Hóa, Khu Vực & Bàn (`MOD-CATALOG-FLOOR`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-32` | Quản lý Mặt hàng (`/products`): thêm/sửa/xóa mềm, giá bán, giá vốn, tồn kho, cờ Mở bán, cờ Món nổi bật (`is_featured`), nhãn ẩm thực | **`IMPLEMENTED`** | [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L82-L96), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart), `CRUD /products` |
| `F-33` | Tải ảnh món ăn từ máy lên máy chủ (kiểm tra Magic Bytes PNG/JPEG/GIF/WebP, nén trên Web & iOS/macOS) | **`IMPLEMENTED`** | `POST /uploads/image`, `GET /public/uploads/<name>` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L5816-L5898)), [local_image_picker_web.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/local_image_picker_web.dart), [AppDelegate.swift](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/ios/Runner/AppDelegate.swift) |
| `F-34` | Chọn ảnh món ăn gốc trên ứng dụng Native Windows (`.exe`) & chạy ứng dụng gốc trên Android | **`NOT VERIFIED`** | `BLOCKED / NOT VERIFIED` trên môi trường macOS hiện tại; `windows/runner` chưa đăng ký `MethodChannel('app.pos/local_image_picker')` ([local_image_picker_stub.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/local_image_picker_stub.dart#L23)) và `myapp/frontend/` không có thư mục `android/`. |
| `F-35` | Quản trị thư viện nhiều ảnh phụ cho 1 món ăn (`product_images`) trên Admin UI | **`PARTIAL`** | Backend `GET /public/products/<id>` đã đọc bảng `product_images` trả mảng `gallery`, nhưng form `CrudPage` trên Admin chỉ chỉnh sửa 1 ảnh đại diện `products.image_url`. |
| `F-36` | Quản lý Cây Nhóm hàng 2 tầng (`/categories`), Loại thuế (`/tax-rates`), Ghi chú món (`/item-notes`), Giờ vàng (`/happy-hours`), Mã giảm giá (`/coupons`), Hình thức thanh toán (`/payment-methods`), Thiết bị (`/devices`) | **`IMPLEMENTED`** | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart), [category_tree.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/category_tree.dart), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3150-L4221) |
| `F-37` | Quản lý Bàn ăn (`/tables`) & đổi nhanh trạng thái bàn cho Thu ngân (`PUT /tables/<id>/status`) | **`IMPLEMENTED`** | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3468-L3515), [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) |
| `F-38` | Quản lý Khu vực bàn (`/areas`) bao gồm mô tả không gian (`ambiance_tag`) & ảnh khu vực (`image_url`) | **`PARTIAL`** | Backend `CRUD /areas` đã hỗ trợ đủ 4 cột (`area_name`, `description`, `ambiance_tag`, `image_url`), nhưng [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L55-L59) trên Admin mới khai báo 2 cột `area_name` và `description`. |

---

### 3.6. Module 6 — Khách Hàng, Liên Hệ & CMS Sự Kiện/Đánh Giá (`MOD-CRM-CMS`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-39` | Quản lý danh sách Khách hàng (`/customers`) & tự động lưu khách mới theo SĐT khi đặt bàn/đặt món | **`IMPLEMENTED`** | `CRUD /customers`, logic upsert khách trong `POST /public/reservations` & `POST /public/orders` |
| `F-40` | Quản lý Ưu đãi & Sự kiện (`/events`) và Đánh giá thực khách (`/reviews`) trên Admin đồng bộ tức thì ra Customer Website | **`IMPLEMENTED`** | `CRUD /events`, `CRUD /reviews` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L1452-L1489)), [menu.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/menu.dart#L156-L185) |
| `F-41` | Quản lý & cập nhật trạng thái xử lý Hộp thư Liên hệ (`/contacts`) trên giao diện Admin | **`PARTIAL`** | API `GET/PUT/DELETE /contacts` hoạt động đúng (đã kiểm chứng trong `e2e_luxury_sync_test.dart`), danh sách đọc tốt trên Admin; tuy nhiên khi mở hộp thoại Sửa trên [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart#L119) (`#L621-L625`), biến `_enumValues['status']` đang gán cứng tập trạng thái của Bàn ăn (`AVAILABLE, OCCUPIED, RESERVED, DISABLED`) gây xung đột khi lưu trạng thái liên hệ (`NEW, READ, REPLIED, ARCHIVED`). |

---

### 3.7. Module 7 — Dashboard Tổng Quan & Báo Cáo Doanh Thu (`MOD-REPORT`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-42` | Dashboard tổng quan: KPI Doanh thu thuần, Số đơn hoàn tất, Bàn đang dùng, Sản phẩm mở bán, Biểu đồ ngày & Top 5 món bán chạy | **`IMPLEMENTED`** | [dashboard_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/dashboard_page.dart), `GET /dashboard/summary` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4878-L4934)) |
| `F-43` | Hiển thị chỉ số Đặt bàn chờ duyệt (`pending_reservations`) & Đặt bàn hôm nay (`today_reservations`) trên Dashboard tổng quan | **`PARTIAL`** | Backend `GET /dashboard/summary` đã trả về `pending_reservations` và `today_reservations`, nhưng `DashboardPage` chưa render 2 trường này (nhân viên xem chỉ số này tại trang `/reservations`). |
| `F-44` | Báo cáo Đơn bán (`/orders`), Lịch sử thanh toán (`/payments`), Tổng kết theo khoảng ngày (`/range`) & Tổng kết tháng theo năm (`/monthly`) | **`IMPLEMENTED`** | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4936-L5025), bộ lọc `DateRangeBar` & chọn năm trong [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart) |
| `F-45` | Màn hình tra cứu Nhật ký hệ thống (`activity_logs`) & Thẻ kho xuất-nhập-tồn (`inventory_transactions`) trên Admin | **`PARTIAL`** | Backend đã tự động ghi đầy đủ dữ liệu vào `activity_logs` và `inventory_transactions` khi phát sinh giao dịch, nhưng chưa mở endpoint đọc & màn hình tra cứu trên Admin. |

---

### 3.8. Module 8 — Bảo Mật, Nhân Sự, RBAC, Thùng Rác & Hệ Thống (`MOD-SEC-SYS`)

| Mã CN | Chức năng nghiệp vụ | Trạng thái | Bằng chứng Mã nguồn / API / Database |
|---|---|:---:|---|
| `F-46` | Đăng nhập JWT nội bộ, khóa tự đăng ký `/register` sau khởi tạo, Rate Limiting chống dò mật khẩu & thu hồi quyền ngay khi `is_active = 0` | **`IMPLEMENTED`** | [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1268-L1314), `#L2332-L2502`, [login_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/login_page.dart) |
| `F-47` | Quản lý Nhân viên (`/employees`): xem, lọc, tạo tài khoản, đổi mật khẩu, đổi vai trò (`ADMIN`/`MANAGER`/`CASHIER`) & khóa/mở khóa | **`IMPLEMENTED`** | [employees_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/employees_page.dart), `GET/POST/PUT /employees` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4357-L4564)) |
| `F-48` | Ma trận Phân quyền (`/roles`): bật/tắt 44 quyền hạn cho `MANAGER` & `CASHIER` và bảo vệ 3 vai trò gốc | **`IMPLEMENTED`** | [roles_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/roles_page.dart), `GET/PUT /permissions` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4673-L4755)) |
| `F-49` | Tạo vai trò tùy chỉnh mới (ví dụ `STAFF`, `HOSTESS`) và gán vai trò đó cho nhân viên | **`PARTIAL`** | Tạo/xóa vai trò tùy chỉnh và gán quyền trên `/roles` hoạt động, nhưng `POST/PUT /employees` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4400), `#L4516`) chặn cứng chỉ nhận 3 vai trò mặc định. |
| `F-50` | Cấu hình Cửa hàng (`/store-settings`): tên quán, địa chỉ, SĐT, email, mã số thuế, tiền tệ, chân hóa đơn & công tắc mở/đóng cửa (`is_open`) | **`PARTIAL`** | Hoạt động đầy đủ cho 8 trường gốc và đồng bộ WebSocket; còn thiếu 2 ô nhập trên Admin UI cho `tagline` & `opening_hours` ([store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart#L20-L28)) và chưa ẩn nút *Lưu* với tài khoản chỉ có `settings.read`. |
| `F-51` | Thùng rác Xóa mềm có lý do (`/void-reasons`): kiểm tra liên kết hóa đơn, Hoàn lại bản ghi hoặc Xóa vĩnh viễn bảo toàn doanh thu | **`IMPLEMENTED`** | [void_reasons_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/void_reasons_page.dart), [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L3850-L4195) • `deleted_records` |
| `F-52` | Xuất bản sao lưu MySQL `.sql` (`GET/POST /backups`) từ Admin Dashboard | **`IMPLEMENTED`** | [backup_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/backup_page.dart), `GET/POST /backups` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4757-L4822)) • `backup_logs` |
| `F-53` | Khôi phục CSDL thực tế từ file `.sql` (`POST /backups/restore`) tự động chạy lại `initDatabase` + `initLuxuryDatabase` | **`NOT VERIFIED`** | Đã kiểm tra mã nguồn [server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4824-L4872) đã gọi đủ 4 hàm khởi tạo/seed sau khi nạp SQL; chưa thực thi lệnh Restore trực tiếp trong Giai đoạn 2 để tuân thủ nghiêm ngặt **Quy tắc 5: Không thay đổi Database trong giai đoạn Audit**. |


---

<!-- Nguồn thành phần 3/4: USER_ROLES_AND_PERMISSIONS.md -->

# USER ROLES AND PERMISSIONS — PHÂN TÍCH NHÓM NGƯỜI DÙNG & MA TRẬN PHÂN QUYỀN (AUDIT GIAI ĐOẠN 2)

---

## 1. Phân Tích Chi Tiết 6 Nhóm Người Dùng Theo Mã Nguồn Thực Tế

### 1.1. `Customer` (Thực khách)
- **Cơ chế định danh & xác thực:**
  - Không dùng bảng `users` nội bộ, không yêu cầu đăng nhập tài khoản.
  - Trên **Customer Website (`myapp/customer-web`)**, mỗi phiên trình duyệt tự sinh một mã `client_token` (`ct_<timestamp>_<random>`) lưu trong `sessionStorage` ([api.ts](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/services/api.ts#L18-L30)) và gửi qua header `X-Client-Token`.
- **Phạm vi quyền hạn được phép:**
  - Chỉ được gọi nhóm endpoint `/public/*` (`GET /public/store`, `/public/showcase`, `/public/menu`, `/public/products/<id>`, `/public/tables`, `/public/events`, `/public/reviews`, `/public/reservations/availability`, `/public/uploads/<name>`, `WS /public/ws`).
  - Được phép tạo mới: Đặt bàn (`POST /public/reservations` — giới hạn `15 req/60s/IP`), Gọi món tại bàn (`POST /public/orders` — giới hạn `25 req/60s/IP`), Gửi liên hệ (`POST /public/contacts` — giới hạn `10 req/60s/IP`).
  - **Cô lập dữ liệu cá nhân:** Chỉ tra cứu được đơn gọi món (`GET /public/orders/<id>`) nếu khớp chính xác `client_token`, và chỉ tra cứu/hủy được lịch đặt bàn (`GET/POST /public/reservations/<code>`) nếu khớp `client_token` **hoặc** khớp số điện thoại đặt bàn ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L898-L934)).
  - Bị chặn hoàn toàn (`HTTP 401`) trước mọi endpoint quản trị và kênh WebSocket nội bộ `/ws`.

### 1.2. `Admin` (Quản trị viên hệ thống — `role_name = 'ADMIN'`)
- **Cơ chế xác thực:** JWT `HS256` thời hạn `7` ngày; mỗi request đều được đối chiếu trực tiếp với CSDL qua `_resolveActiveUser()` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1268-L1294)) để kiểm tra `users.is_active == 1` và vai trò hiện hành.
- **Đặc quyền tối cao:**
  - Hàm `canRead()` và `canWrite()` trả về `true` ngay lập tức cho `ADMIN` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1316-L1345)).
  - **Độc quyền chỉ dành riêng cho `ADMIN`** (kiểm tra cứng bằng `isAdmin(r)` hoặc `callerRole == 'ADMIN'`):
    1. Quản lý danh sách nhân viên, thêm nhân viên, đổi vai trò/mật khẩu và khóa/mở khóa tài khoản (`GET/POST /employees`, `PUT /employees/<id>`). *Có chốt chặn chống Admin tự khóa hoặc tự hạ quyền chính mình ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4492-L4525)).*
    2. Xem, tạo, sửa, xóa vai trò hệ thống (`GET/POST/PUT/DELETE /roles`) — *có chốt chặn bảo vệ không cho phép xóa hoặc đổi tên 3 vai trò gốc `ADMIN`, `MANAGER`, `CASHIER`.*
    3. Xem và bật/tắt ma trận phân quyền (`GET /permissions`, `PUT /permissions/<role>/<permission>`).
    4. Xem danh sách, xuất bản sao lưu `.sql` và khôi phục CSDL (`GET/POST /backups`, `POST /backups/restore`).
    5. Mặc định là vai trò duy nhất nắm quyền sửa cấu hình cửa hàng (`settings.write`).

### 1.3. `Manager` (Quản lý cửa hàng — `role_name = 'MANAGER'`)
- **Cơ chế kiểm soát quyền:** Không còn vượt quyền cứng; 100% quyền đọc/ghi của `MANAGER` được kiểm tra động từ bảng `role_permissions` trong MySQL ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L1316-L1354)).
- **Quyền hạn mặc định thực tế trong CSDL (`43 / 44` mã quyền):**
  - Được cấp toàn bộ quyền xem và thêm/sửa/xóa vận hành trên: Tổng quan Dashboard, Đặt bàn, Bán hàng POS & Bố trí nút bán, Khu vực & Bàn ăn, Mặt hàng, Nhóm hàng, Loại thuế, Gia vị, Ghi chú món, Giờ vàng, Mã giảm giá, Khách hàng, Hình thức thanh toán, Thiết bị, Lý do xóa/trả (Thùng rác), Ưu đãi & Sự kiện, Đánh giá khách hàng, Hộp thư liên hệ và cả 4 Báo cáo doanh thu.
  - Được xem cấu hình cửa hàng (`settings.read`), nhưng **mặc định không có quyền sửa cấu hình cửa hàng (`settings.write`)** trừ khi Admin chủ động bật thêm trên trang Phân quyền.
  - **Không có quyền** truy cập Quản lý nhân viên (`/employees`), Phân quyền (`/roles`, `/permissions`) và Sao lưu/Khôi phục (`/backups`).

### 1.4. `Cashier` (Thu ngân / POS — `role_name = 'CASHIER'`)
- **Quyền hạn mặc định thực tế trong CSDL (`21 / 44` mã quyền):**
  - **Nghiệp vụ bán hàng & thu ngân:** Được xem màn hình POS (`layout.read`), tạo đơn & gộp món (`POST /orders`), thanh toán đơn/bàn (`orders.checkout`, `POST /orders/<id>/checkout`, `POST /tables/<id>/checkout`), đổi trạng thái bàn phục vụ (`PUT /tables/<id>/status`), xem đơn bán & lịch sử thanh toán (`orders.read`, `payments.read`) và xem Dashboard (`dashboard.read`).
  - **Nghiệp vụ khách hàng & đặt bàn:** Được xem/thêm/sửa hồ sơ khách hàng (`customers.read`, `customers.write`) và xem/duyệt/xếp bàn/nhận khách đặt bàn sang POS (`reservations.read`, `reservations.write`).
  - **Tra cứu danh mục chỉ đọc (`Read-Only`):** Chỉ được xem Mặt hàng, Nhóm hàng, Gia vị, Ghi chú món, Giờ vàng, Mã giảm giá, Khu vực, Bàn ăn, Hình thức thanh toán, Sự kiện, Đánh giá và Hộp thư liên hệ — **không được thêm, sửa hay xóa** các danh mục này.
  - **Bị chặn hoàn toàn:** Thuế (`tax-rates`), Báo cáo tổng kết khoảng/tháng (`range`, `monthly`), Thùng rác xóa mềm (`void-reasons`), Thiết bị (`devices`), Cấu hình cửa hàng (`settings`), Nhân viên, Phân quyền và Sao lưu.

### 1.5. `Staff` (Nhân viên Lễ tân / Phục vụ)
- **Hiện trạng trong mã nguồn:**
  - Hệ thống **không khởi tạo vai trò riêng tên `STAFF` hoặc `WAITER`** trong bảng `roles`.
  - Theo tài liệu [README.md](file:///Users/aigen/Downloads/bai_thu-main/README.md#L33) và mã nguồn `seedLuxuryGastronomy()` ([luxury_module.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/luxury_module.dart#L194-L200)), nhân viên Lễ tân và Phục vụ được thiết kế **sử dụng chung tài khoản vai trò `CASHIER`** (vì `CASHIER` đã được cấp đầy đủ bộ quyền Lễ tân `reservations.read/write` để duyệt/xếp bàn và bộ quyền Phục vụ `POST /orders` để ghi món vào bàn).
  - *Phát hiện giới hạn mở rộng vai trò:* Dù Admin có thể tạo thêm vai trò mới tên `STAFF` trong bảng `roles` qua `POST /roles`, API `POST /employees` và `PUT /employees/<id>` hiện đang kiểm tra danh sách cứng `['ADMIN', 'MANAGER', 'CASHIER']` nên chưa thể gán vai trò tùy chỉnh này cho nhân viên.

### 1.6. `Kitchen Staff` (Nhân viên Bếp)
- **Hiện trạng trong mã nguồn:**
  - **Chưa triển khai (`OUT OF SCOPE` cho giai đoạn hiện tại / Dự phòng mở rộng POS tương lai).**
  - CSDL đã dự phòng sẵn các giá trị trạng thái bếp trong schema (`orders.status` có `'CONFIRMED'`, `'PREPARING'`, `'SERVED'`; `order_items.status` có `'NEW'`, `'PREPARING'`, `'SERVED'`), nhưng chưa có vai trò `KITCHEN`, chưa có API cập nhật tiến độ chế biến từng món và chưa có màn hình hiển thị bếp (KDS). Hiện tại ghi chú khẩu vị của khách được lưu trực tiếp trên `order_items.note` để thu ngân/phục vụ chuyển thông tin cho bếp.

---

## 2. Bảng Đối Chiếu Toàn Bộ 44 Quyền Hạn Thực Tế Trong MySQL (`permissions` & `role_permissions`)

*(Trích xuất trực tiếp bằng truy vấn chỉ đọc từ container `restaurant_mysql`)*

| Nhóm Nghiệp Vụ | Mã Quyền (`permission_code`) | Tên Hiển Thị | `ADMIN` | `MANAGER` (Mặc định) | `CASHIER` / `Staff` (Mặc định) |
|---|---|---|:---:|:---:|:---:|
| **Tổng quan** | `dashboard.read` | Xem tổng quan | ✅ *(Toàn quyền)* | ✅ | ✅ |
| **Đặt bàn** | `reservations.read` | Xem lịch đặt bàn | ✅ | ✅ | ✅ |
| **Đặt bàn** | `reservations.write` | Duyệt & xếp đặt bàn / Mở POS | ✅ | ✅ | ✅ |
| **Bán hàng POS** | `layout.read` | Xem màn hình bán POS | ✅ | ✅ | ✅ |
| **Bán hàng POS** | `layout.write` | Sửa bố trí nút bán nhanh | ✅ | ✅ | ❌ |
| **Đơn & Thanh toán** | `orders.read` | Xem đơn bán | ✅ | ✅ | ✅ |
| **Đơn & Thanh toán** | `orders.checkout` | Thanh toán đơn hàng | ✅ | ✅ | ✅ |
| **Đơn & Thanh toán** | `payments.read` | Xem thanh toán | ✅ | ✅ | ✅ |
| **Khu vực & Bàn** | `areas.read` / `areas.write` | Xem / Sửa khu vực | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Khu vực & Bàn** | `tables.read` / `tables.write` | Xem / Sửa & xóa bàn *(Lưu ý: `CASHIER` vẫn đổi được trạng thái bàn qua `/tables/<id>/status`)* | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Thực đơn** | `products.read` / `products.write` | Xem / Sửa mặt hàng & ảnh | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Thực đơn** | `categories.read` / `categories.write` | Xem / Sửa nhóm hàng | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Thực đơn** | `tax-rates.read` / `tax-rates.write` | Xem / Sửa loại thuế | ✅ / ✅ | ✅ / ✅ | ❌ / ❌ |
| **Thực đơn** | `spices.read` / `spices.write` | Xem / Sửa gia vị | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Thực đơn** | `item-notes.read` / `item-notes.write` | Xem / Sửa ghi chú món | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Khuyến mãi** | `happy-hours.read` / `happy-hours.write` | Xem / Sửa giờ vàng | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Khuyến mãi** | `coupons.read` / `coupons.write` | Xem / Sửa mã giảm giá | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **CRM & CMS** | `customers.read` / `customers.write` | Xem / Sửa khách hàng | ✅ / ✅ | ✅ / ✅ | ✅ / ✅ |
| **CRM & CMS** | `contacts.read` / `contacts.write` | Xem / Xử lý hộp thư liên hệ | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **CRM & CMS** | `reviews.read` / `reviews.write` | Xem / Quản lý đánh giá | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **CRM & CMS** | `events.read` / `events.write` | Xem / Quản lý ưu đãi & sự kiện | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Báo cáo** | `range.read` / `monthly.read` | Xem tổng kết khoảng / tháng | ✅ / ✅ | ✅ / ✅ | ❌ / ❌ |
| **Hệ thống** | `payment-methods.read` / `.write` | Xem / Sửa hình thức thanh toán | ✅ / ✅ | ✅ / ✅ | ✅ / ❌ |
| **Hệ thống** | `void-reasons.read` / `.write` | Xem / Khôi phục & xóa thùng rác | ✅ / ✅ | ✅ / ✅ | ❌ / ❌ |
| **Hệ thống** | `devices.read` / `devices.write` | Xem / Sửa thiết bị | ✅ / ✅ | ✅ / ✅ | ❌ / ❌ |
| **Hệ thống** | `settings.read` / `settings.write` | Xem / Sửa cấu hình cửa hàng | ✅ / ✅ | ✅ / ❌ | ❌ / ❌ |
| **Độc quyền Admin** | `/employees`, `/roles`, `/permissions`, `/backups` | Nhân sự, Vai trò, Phân quyền, Sao lưu SQL | ✅ *(isAdmin)* | ❌ | ❌ |

---

## 3. Các Điểm Lệch Phân Quyền Giữa Giao Diện & Backend Đã Phát Hiện

1. **Vai trò tùy chỉnh tạo mới không thể gán cho nhân viên (`PARTIAL`):**
   - `RolesPage` và `POST /roles` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4237-L4268)) cho phép Admin tạo vai trò mới (ví dụ `STAFF`, `HOSTESS`) và bật/tắt quyền trong `role_permissions`. Tuy nhiên `POST /employees` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4400)) và `PUT /employees/<id>` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L4516)) chặn cứng chỉ cho phép 3 chuỗi `'ADMIN'`, `'MANAGER'`, `'CASHIER'`, dẫn đến vai trò thứ 4 trở đi chưa thể gán cho nhân sự.
2. **Màn hình `StoreSettingsPage` chưa khóa nút Lưu đối với tài khoản chỉ có `settings.read`:**
   - Mặc định `MANAGER` có `settings.read` nhưng không có `settings.write`. Trên giao diện [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart), các ô nhập và nút *Lưu* vẫn ở trạng thái cho phép bấm; khi `MANAGER` bấm lưu mới bị Backend `PUT /settings` chặn trả lỗi `HTTP 403`.
3. **Màn hình `ReservationsPage` và nút tắt `AppShell` chưa ẩn nút thao tác ghi theo quyền động:**
   - Nếu Admin thu hồi quyền `reservations.write` của `CASHIER` (chỉ giữ `reservations.read`), [reservations_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/reservations_page.dart) vẫn hiển thị các nút *Đặt bàn mới*, *Duyệt & Xếp bàn*, *Nhận khách → Mở POS* trên thẻ giao diện (Backend vẫn bảo vệ an toàn bằng `canWrite(r, db, 'reservations')` trả `HTTP 403`). Tương tự, nút tắt *Lịch đặt bàn* trên thanh đỉnh [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L531-L548) luôn hiển thị cố định không phụ thuộc `reservations.read`.
4. **Hàm kiểm tra quyền tạo đơn và thanh toán POS gán cứng theo tên vai trò `CASHIER` / `MANAGER`:**
   - Trong `POST /orders` ([server.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/backend/bin/server.dart#L2530-L2535)), `POST /orders/<id>/checkout` (`#L2985-L2990`) và `POST /tables/<id>/checkout` (`#L3035-L3040`), điều kiện kiểm tra là `role != 'ADMIN' && role != 'MANAGER' && role != 'CASHIER' && !await canWrite(r, db, 'orders')`. Vì dùng toán tử `&&`, nếu Admin tắt quyền `orders.checkout` của `CASHIER` trên trang Phân quyền thì `CASHIER` vẫn thanh toán được ở tầng API do tên vai trò vẫn là `'CASHIER'`.


---

<!-- Nguồn thành phần 4/4: BUSINESS_FLOW_OVERVIEW.md -->

# BUSINESS FLOW OVERVIEW — LUỒNG DỮ LIỆU GIỮA CÁC MODULE (AUDIT GIAI ĐOẠN 2)

---

## 1. Luồng 1: Đặt Bàn Trực Tuyến (Kèm Món Đặt Trước) → Lễ Tân Duyệt → Mở Đơn POS → Thanh Toán

Đây là luồng tích hợp xuyên suốt nhiều module nhất trong hệ thống (`MOD-MENU-CART` → `MOD-RESERVATION` → `MOD-CRM-CMS` → `MOD-POS-ORDER` → `MOD-REPORT`):

```mermaid
sequenceDiagram
    autonumber
    participant CW as Customer Website (:8084)
    participant API as Shared Backend (:8082)
    participant DB as MySQL 8.4 (:3308)
    participant AD as Admin & POS (:8083)

    CW->>API: GET /public/reservations/availability?date=...&party_size=4
    API->>DB: Đọc dining_tables (status != DISABLED) & reservations (PENDING/CONFIRMED/SEATED)
    API-->>CW: Trả ma trận khung giờ 11:00-21:00 & sức chứa còn lại

    CW->>API: POST /public/reservations (Thông tin khách + items đặt trước + X-Client-Token)
    API->>DB: Transaction: Upsert customers -> Insert reservations (PENDING) + reservation_items
    API-->>AD: WS /ws Broadcast "NEW_RESERVATION"
    API-->>CW: HTTP 201 + Mã RSV-XXXXXX

    AD->>API: PUT /reservations/:id (status="CONFIRMED", table_id=Bàn VIP)
    API->>DB: Update reservations + dining_tables (status="RESERVED" nếu hẹn hôm nay)
    API-->>CW: WS /public/ws Broadcast "RESERVATION_STATUS_CHANGED"
    CW->>API: GET /public/reservations/RSV-XXXXXX
    API-->>CW: Cập nhật thẻ điện tử -> "Đã xác nhận & giữ bàn"

    Note over AD,DB: Khi thực khách đến nhà hàng nhận bàn
    AD->>API: POST /reservations/:id/seat (table_id)
    API->>DB: Transaction (FOR UPDATE): dining_tables -> "OCCUPIED", tạo orders (OPEN, WEB_PREORDER) + order_items (tính thuế VAT & Giờ vàng), gắn seated_order_id & status="SEATED"
    API-->>AD: WS /ws Broadcast "NEW_ORDER" + "RESERVATION_UPDATED"

    AD->>API: POST /tables/:tableId/checkout (method_id, coupon_code)
    API->>DB: Transaction: orders -> "COMPLETED", tạo payments ("SUCCESS"), trừ products.stock_quantity, ghi inventory_transactions, dining_tables -> "AVAILABLE"
```

---

## 2. Luồng 2: Thực Khách Gọi Món Tại Bàn & Cộng Dồn Đơn Tại Quầy POS

```mermaid
flowchart LR
    A["Khách tại bàn / Thu ngân\nChọn món + Ghi chú khẩu vị"] --> B{"Kiểm tra Cửa hàng\n& Khóa Kho (FOR UPDATE)"}
    B -->|"is_open = 0 hoặc\nVượt tồn kho khả dụng"| ERR["Từ chối HTTP 400 / 403\nBáo rõ số phần còn lại"]
    B -->|"Hợp lệ"| C{"Bàn đang có đơn OPEN?"}
    C -->|"Khách quét bàn trống\n(POST /public/orders)"| D["Tạo đơn mới KH-xxxx (OPEN)\nĐổi bàn -> OCCUPIED\nGắn client_token riêng tư"]
    C -->|"Nhân viên gọi thêm món\n(POST /orders allowMerge)"| E["Gộp thêm order_items vào đơn OPEN cũ\nCộng dồn subtotal, tax_amount, total_amount"]
    D --> F["Giữ chỗ tồn kho khả dụng\n(Chưa trừ kho vật lý)"]
    E --> F
    F --> G["Thanh toán Checkout\n(Đơn lẻ hoặc Gộp toàn bàn)"]
    G --> H["Trừ products.stock_quantity\nGhi payments & inventory_transactions\nTrả bàn -> AVAILABLE"]
```

### Quy tắc đồng bộ trạng thái Bàn (`dining_tables.status`) và Tồn kho:
- **Giai đoạn giữ chỗ (`OPEN`):** Khi đơn đang mở, cột `products.stock_quantity` (tồn kho vật lý) chưa bị trừ, nhưng mọi API đọc thực đơn (`GET /public/menu`, `GET /products`) và API tạo đơn (`_assertAndLockAvailableStockInTx`) đều trừ đi tổng `order_items.quantity` đang nằm trong các đơn mở để ngăn hai bàn cùng đặt lố phần hàng cuối cùng.
- **Giai đoạn hoàn tất (`COMPLETED`):** Chỉ khi thu ngân bấm **Xác nhận thu tiền**, tồn kho vật lý mới bị trừ chính thức, phát sinh bản ghi `inventory_transactions (txn_type = 'SALE')`, và nếu bàn không còn đơn mở nào khác thì `dining_tables.status` tự động trở về `'AVAILABLE'`.

---

## 3. Luồng 3: Đồng Bộ Hai Chiều Thời Gian Thực (Dual-Channel WebSocket Architecture)

Để vừa đảm bảo **đồng bộ tức thì** giữa hai Frontend vừa **không làm lộ dữ liệu nội bộ** (tên khách, số điện thoại, doanh thu, mã đơn nội bộ) ra kênh công khai, Backend tách riêng 2 kênh WebSocket:

| Nguồn phát sinh thay đổi | Endpoint kích hoạt | Tín hiệu gửi tới Admin/POS (`/ws` — Yêu cầu JWT) | Tín hiệu gửi tới Customer Web (`/public/ws` — Đã lọc PII) | Hành động tự động trên Frontend nhận |
|---|---|---|---|---|
| Admin sửa Món, Nhóm, Giờ vàng, Coupon, Gia vị, Ghi chú | `POST/PUT/DELETE /products`, `/categories`, `/happy-hours`, `/coupons`... | `DATA_CHANGED` (`{entity, id}`) | `MENU_UPDATED` (`{entity}`) | `StoreContext.refreshAll()` tải lại thực đơn & khuyến mãi mới nhất trên Customer Web. |
| Admin sửa Cấu hình quán, Sự kiện, Đánh giá hoặc Restore DB | `PUT /settings`, `CRUD /events`, `/reviews`, `POST /backups/restore` | `STORE_UPDATED` / `REFRESH` | `STORE_UPDATED` | Cập nhật ngay tên quán, giờ mở cửa, trạng thái `is_open`, sự kiện & đánh giá. |
| Khách đặt bàn mới trên Customer Web | `POST /public/reservations` | `NEW_RESERVATION` (kèm tên khách, số người, ngày giờ) | `RESERVATION_CREATED` (chỉ kèm `reservation_date`) | Trang `/reservations` trên Admin tự nạp dòng mới; các khách khác đang chọn giờ tự cập nhật lại slot trống. |
| Admin duyệt / đổi bàn / hủy / nhận khách đặt bàn | `PUT /reservations/<id>`, `POST /reservations/<id>/seat` | `RESERVATION_UPDATED` (+ `NEW_ORDER` khi mở POS) | `RESERVATION_STATUS_CHANGED` (`{reservation_code, status}`) + `TABLES_UPDATED` | Thẻ đặt bàn trên màn hình khách đang mở tự chuyển sang *Đã xác nhận & giữ bàn* kèm số bàn. |
| Khách gửi Form Liên hệ | `POST /public/contacts` | `NEW_CONTACT` (`{message_id, full_name, subject}`) | *(Không phát công khai)* | Thông báo cho bộ phận quản trị xử lý hộp thư `/contacts`. |

---

## 4. Luồng 4: Vòng Đời Xóa Mềm Kèm Lý Do & Bảo Toàn Dữ Liệu Lịch Sử (`MOD-SEC-SYS`)

```mermaid
flowchart LR
    DEL["Admin/Manager nhấn Xóa danh mục\n(Bắt buộc nhập Lý do xóa)"] --> SOFT["Gán deleted_at = NOW()\nLưu bản ghi + lý do vào deleted_records"]
    SOFT --> HIDE["Tự động ẩn khỏi Thực đơn Khách,\nMàn hình POS & Bảng danh mục"]
    HIDE --> TRASH["Trang Thùng Rác (/void-reasons)"]
    TRASH -->|"Nhấn Hoàn lại"| REST["POST /void-reasons/:id/restore\nXóa deleted_at -> Khôi phục nguyên trạng"]
    TRASH -->|"Nhấn Xóa luôn"| REL["GET /void-reasons/:id/relations\nĐếm số hóa đơn / món / bàn đang tham chiếu"]
    REL -->|"Xác nhận Xóa vĩnh viễn"| HARD["Transaction: Gỡ khóa ngoại liên kết (SET NULL)\nXóa dòng gốc & xóa khỏi deleted_records\n(Bảo toàn 100% doanh thu hóa đơn lịch sử)"]
```

---

## 5. Luồng 5: Luồng Dữ Liệu Tổng Hợp Báo Cáo & Đối Soát Doanh Thu (`MOD-REPORT`)

- **Nguồn dữ liệu đầu vào duy nhất cho doanh thu:** Chỉ các bản ghi trong bảng `orders` có `status = 'COMPLETED'` (và bảng `payments` đi kèm `payment_methods`) nằm trong biên thời gian `[from 00:00:00, to + 1 day)` mới được tổng hợp vào:
  - `GET /dashboard/summary`: Tính `SUM(total_amount)`, `COUNT(*)`, `AVG(total_amount)`, chuỗi doanh thu theo ngày (`GROUP BY DATE(created_at)`) và Top 5 món (`SUM(order_items.quantity)`).
  - `GET /reports/range` & `GET /reports/monthly`: Đối soát doanh thu theo từng ngày và từng tháng trong năm.
  - `GET /reports/orders` & `GET /reports/payments`: Đối soát chi tiết tới từng mã hóa đơn và phương thức thu tiền.


---
