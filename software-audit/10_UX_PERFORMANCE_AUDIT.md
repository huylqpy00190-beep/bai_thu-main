# 10_UX_PERFORMANCE_AUDIT — KIỂM TOÁN UX/UI, RESPONSIVE 5 KHUNG NHÌN & HIỆU NĂNG (GIAI ĐOẠN 10)

- **Hồ sơ thuộc bộ tài liệu:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit) • Sổ theo dõi: [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) • Quy tắc: [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md)
- **Chế độ kiểm toán:** Read-Only 100% (`0` chỉnh sửa mã nguồn ứng dụng, `0` biến đổi dữ liệu MySQL)
- **Tóm tắt phạm vi hồ sơ:** Tổng hợp toàn vẹn kết quả Giai đoạn 10 (Đánh giá 18 tiêu chí UX/UI từ góc nhìn Thực khách & Nhân viên nhà hàng, đo đạc trình duyệt thực tế tại `1440px`, `1280px`, `768px`, `390px`, `360px`, phân tích gói `main.dart.js` `3.39 MB`, hình ảnh, animation và kế hoạch cải thiện UI).

---

<!-- Nguồn thành phần 1/4: UX_AUDIT.md -->

# UX & UI AUDIT — KIỂM TOÁN TRẢI NGHIỆM & GIAO DIỆN NGƯỜI DÙNG (GIAI ĐOẠN 10)

> [!IMPORTANT]
> Báo cáo này đánh giá toàn diện 18 hạng mục UX/UI từ **2 góc nhìn thực tế**: **(1) Thực khách Fine Dining** trên Customer Website (`http://localhost:8084` — `APP-01`) và **(2) Thu ngân / Lễ tân / Quản lý** trên Admin & POS Dashboard (`http://localhost:8083` — `APP-02`), dựa trên kiểm tra trực tiếp mã nguồn CSS/TSX/Flutter kết hợp đo đạc trên trình duyệt thực tế. Không sửa code và không thay đổi Database.

---

## 1. Đánh giá Hệ thống Thị giác: Bố cục, Màu sắc, Typography, Khoảng cách & Tính nhất quán (Hạng mục #1 – #5)

| Tiêu chí | Customer Website (`APP-01` — React) | Admin & POS Dashboard (`APP-02` — Flutter) | Vấn đề Cụ thể Phát hiện |
| :--- | :--- | :--- | :--- |
| **1. Bố cục (`Layout`)** | Editorial Chiaroscuro xen kẽ chương tối (`#0C0A09`) và chương giấy kem (`#F4EFE6`), lưới bất đối xứng, lookbook món ăn và ngăn kéo trượt (`atelier-modal`). | Bento Dashboard 3 cột trên POS (`/layout`: Sidebar `272px` + Lưới bàn/món + Hóa đơn) và bảng `DataTable` / thẻ trên các trang CRUD. | • Trên `/products` (`APP-02`), bảng `DataTable` tràn ngang ngay cả ở màn hình rộng `1440px`, cắt mất cột `Tồn kho` và cột nút `Sửa/Xóa` ([crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart)).<br>• Trên `/layout` ở Laptop `1280px`, khung hóa đơn bên phải bị sập thành tab ẩn do trừ `272px` Sidebar còn `1008px < 1120px` ([design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L20)). |
| **2. Màu sắc & Độ tương phản WCAG** | Tông Đen Obsidian `#0C0A09`, Kem `#F4EFE6`, Vàng đồng `#C8A46B`, Đỏ rượu `#7A1A28` ([tokens.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/tokens.css#L3-L39)). Tương phản chữ chính `#F6F1E9` đạt `17.5:1` (AAA). | Tông Trắng sương `#F5F7F6`, Xanh lục bảo `#059669`, Than chì `#111827` ([design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L39-L68)). | • **`[UI-COLOR-01]` Không đạt WCAG AA trên toàn bộ nút CTA chính của Admin/POS:** Chữ trắng `#FFFFFF` (`14px`) trên nền xanh `#059669` (`AppButtonStyles.primary`, `#L402`) chỉ đạt tỷ lệ tương phản **`3.77 : 1`** (thấp hơn chuẩn tối thiểu `4.5 : 1`).<br>• **`[UI-COLOR-02]`:** Chữ phụ `--text-muted` (`#8C8073`) cỡ nhỏ `<12px` trên nền thẻ `--bg-obsidian-elevated` (`#211C19`) của Customer Web giảm xuống **`4.15 : 1`** (`< 4.5 : 1`). |
| **3. Typography** | 3 họ font có cá tính rõ nét: `Cormorant Garamond` (Display), `Plus Jakarta Sans` (Body), `JetBrains Mono` (`tabular-nums` cho giá tiền/mã đơn). | System Sans / Roboto + Noto Sans tải động từ Google CDN, phân cấp `12px–28px` rõ ràng. | • **`[UI-TYPE-01]` Lạm dụng chữ siêu nhỏ `< 12px` trên Customer Web:** Đo thực tế có **18 selector CSS** hiển thị từ **`9.92px` đến `11.84px`**, bao gồm nhãn 5 nút thanh điều hướng di động `.mobile-dock-btn` (`10.88px`), huy hiệu giỏ `.mobile-dock-badge` (`9.92px`), `.badge-pill` (`11.52px`) và `.eyebrow` (`11.84px`). |
| **4. Khoảng cách (`Spacing`)** | Nhịp thở thoáng (`--section-py: clamp(4.5rem, 8.5vw, 8.25rem)`), padding container linh hoạt. | Hệ bội số `4px` (`AppSpacing`), thoáng trên thẻ nhưng chật trên `DataTable` nhiều cột. | • Ở `CartDrawer.tsx` (`#L298-L328`), các nút icon `-`, `+`, `Trash2` có **`padding: 0`**, khoảng cách sát chữ số khiến ngón tay rất dễ bấm nhầm xóa món hoặc tăng/giảm sai. |
| **5. Tính nhất quán Thương hiệu** | Đồng bộ tuyệt đối nhận diện *"L'Âme & Lửa — Contemporary Wood-Fire Gastronomy"* trên cả 5 trang. | Đồng bộ nội bộ giữa các trang CRUD, nhưng **tách rời hoàn toàn khỏi thương hiệu nhà hàng**. | • **`[UI-CONSIST-01]` Đứt gãy nhận diện giữa 2 hệ thống:** Trong khi trang `/login` của Admin nạp tên *"L'Âme & Lửa"*, ngay khi đăng nhập vào trong thì Sidebar ([app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L133)) và `<title>` lại ghi cứng `"Restaurant POS"` với bảng màu xanh lá kiểu chuỗi trà sữa/cà phê, hoàn toàn đối lập với thương hiệu Fine Dining của nhà hàng. |

---

## 2. Đánh giá Góc nhìn Thực khách: Điều hướng, Tìm kiếm, Đặt bàn & Đặt món (Hạng mục #6 – #10)

### 2.1. Điều hướng & Khả năng Tìm kiếm (Hạng mục #6 & #7)
- **Điểm tốt:** Header tự ẩn mượt khi cuộn xuống và hiện lại khi cuộn lên ([Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L94-L98)), có thanh tiến độ đọc trang, menu rèm toàn màn hình (Curtain Menu) kèm ảnh preview sang trọng, và thanh tìm kiếm/lọc tức thì (`0ms` độ trễ mạng) trên `/menu`.
- **Các điểm gây bối rối / khó sử dụng cụ thể:**
  1. **Huy hiệu mã đơn `KH-...` trên Header dẫn sai chỗ ([Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L178-L185)):** Khi khách vừa gửi đơn tại bàn (`activeOrderCode` có mã `KH-...`), bấm vào pill mã đơn trên Header lại chỉ chuyển URL sang `/menu` mà **không mở `CartDrawer`** (nơi duy nhất hiển thị thẻ trạng thái đơn `trackedOrder`), khiến khách tưởng chức năng xem đơn bị hỏng.
  2. **Ô tìm kiếm trên `/menu` quá mảnh và thiếu nút xóa nhanh từ khóa:** Ô `<input>` trong `.menu-search-box` cao chỉ **`26px`** trên Mobile `360px`/`390px`, đồng thời `global.css` (`#L74-L79`) ẩn nút `::-webkit-search-cancel-button` mặc định khiến khách phải bấm giữ phím Backspace để xóa từ khóa dài.

### 2.2. Quy trình Đặt bàn (`/reservation` — Hạng mục #8)
- **Điểm tốt:** Chia 3 bước trực quan trên cùng một trang (Chọn ngày/khách/không gian → Chọn khung giờ thực tế → Thông tin & ghi chú dị ứng/dịp kỷ niệm), tích hợp liền mạch tab *Tra cứu mã đặt bàn*.
- **Ma sát thao tác & Lỗi bố cục:**
  1. **Che khuất nút chốt đặt bàn trên Mobile nhỏ `360px`:** Thanh nổi `MobileBottomDock` (`z-index: 880`) kết hợp nút tròn cuộn lên `ScrollTopOrb` (`38x38px`) đè lên vùng nút CTA cuối trang `"XÁC NHẬN ĐẶT BÀN NGAY"` và dòng lưu ý xác nhận khi cuộn tới đáy form.
  2. **Quá tải thông tin khi chọn sẵn món đặt trước:** Khách muốn đặt bàn kèm món phải chuyển qua lại `/menu` → thêm vào khay → mở `CartDrawer` → chuyển tab *"Đặt trước kèm bàn"* → bấm chuyển sang `/reservation?with_preorder=1` (5 bước qua 2 trang và 1 drawer).

### 2.3. Quy trình Đặt món (`MenuPage` → `DishDetailModal` → `CartDrawer` — Hạng mục #9)
1. **Quá nhiều thao tác đóng mở cưỡng bức (`[UX-FLOW-01]` — [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx#L86-L87)):**
   - Mỗi lần khách mở chi tiết 1 món để chọn độ chín (*Medium Rare*) và bấm *"Thêm vào khay"*, code gọi liên tiếp `closeDishDetail(); openCart();` — **tự động bung ngăn kéo Giỏ hàng che kín thực đơn**! Một bàn 4 người chọn 6 món có ghi chú phải bấm đóng Giỏ hàng lặp đi lặp lại **5 lần** mới chọn xong thực đơn.
2. **Nút tăng/giảm số lượng và xóa món cực kỳ khó nhấn trên cảm ứng (`[UX-TOUCH-01]`):**
   - Trong [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L312-L328), nút `-` và `+` có kích thước vùng chạm thực tế chỉ **`13 × 13 px`** (nhỏ hơn **11 lần** diện tích chuẩn `44 × 44 px` = `1,936 px²` vs `169 px²`!), nút thùng rác xóa món rộng chỉ **`15 px`**, và trong `DishDetailModal` nút `-`/`+` cũng chỉ đạt **`15 × 15 px`**.
3. **Ô nhập ghi chú món trong `CartDrawer` kích hoạt tự động phóng to (Auto-Zoom) trên iPhone (`[UX-MOB-01]`):**
   - Ô `<input placeholder="Ghi chú khẩu vị riêng cho món này...">` ([CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L332-L347)) đặt cứng `fontSize: '0.78rem'` (`12.48px`) mà không gắn class `.field-input`, nên không được hưởng quy tắc `font-size: 16px !important` của `responsive.css`, khiến Safari trên iOS tự zoom lệch khung hình khi chạm vào gõ.
4. **Chặn gọi thêm món lượt 2 tại bàn:** Khi bàn đã `OCCUPIED`, danh sách chọn bàn trong `CartDrawer` trống rỗng đối với bàn của chính khách đang ngồi.

---

## 3. Đánh giá Góc nhìn Nhân viên Nhà hàng (Thu ngân / Lễ tân / Quản lý trên `APP-02`)

1. **Ma sát lớn cho Thu ngân trên màn hình POS Laptop `1280×800` (`sale_layout_page.dart`):**
   - Máy POS cảm ứng tiêu chuẩn tại quầy thu ngân thường có độ phân giải `1280×800` hoặc `1366×768`. Tại `1280×800`, do Sidebar trái chiếm cứng `272px` (không có nút thu gọn *Collapse Sidebar* thành thanh icon `64px`!), phần không gian còn lại chỉ đạt `1008px`, làm giao diện POS mất chế độ hiển thị song song *Thực đơn + Hóa đơn* và ép thu ngân phải bấm chuyển qua lại giữa các tab `Bàn` / `Chọn món` + thanh đáy `"Xem hóa đơn"` — tăng gấp đôi số lần chạm trên mỗi hóa đơn!
2. **Cắt chữ tên bàn ở cuối chuỗi gây nhầm bàn (`sale_layout_page.dart`):**
   - Tên bàn được đặt theo mẫu `"Bàn Thượng Uyển G-01"`, `"Bàn Thượng Uyển G-02"`, `"Phòng VIP Bordeaux 01"`, `"Phòng VIP Bordeaux 02"`. Trên lưới bàn ở `768px` (4 cột) và `360px` (2 cột), thẻ bàn cắt `ellipsis` thành **`"Bàn Thượng U..."`** và **`"Phòng VIP Bor..."`** — che mất đúng ký hiệu số bàn `G-01`/`G-02`/`01`/`02` quan trọng nhất ở cuối chuỗi!
3. **Thiếu thao tác Sửa/Hủy đơn đang mở & Thiếu cảnh báo Hộp thư Liên hệ:**
   - Nhân viên nhập nhầm món vào đơn `OPEN` không có nút hủy món hay hủy đơn; quản lý mở Hộp thư liên hệ (`/contacts`) chỉ xem hoặc xóa được chứ không có nút đánh dấu *Đã gọi tư vấn cho khách*.

---

## 4. Đánh giá Trạng thái Loading, Empty, Error, Thông báo, Animation & Trợ năng (Hạng mục #11 – #15, #18)

| Hạng mục | Hiện trạng & Điểm Mạnh | Lỗi / Rủi ro Cụ thể Phát hiện |
| :--- | :--- | :--- |
| **11. Trạng thái Loading** | • Customer Web có `.skeleton` shimmer đồng bộ tông vàng đồng trong `DishDetailModal` và spinner khi gửi form.<br>• Admin có `AppLoadingState` rõ ràng. | **`BrandPreloader.tsx` (`#L23-L34`) khóa cứng màn hình `1.55 giây`** bằng `setTimeout` giả lập (`12% -> 58% -> 92% -> 100%`) ngay cả khi API nội bộ đã tải xong trong `4ms`, làm chậm tương tác đầu tiên một cách không cần thiết. |
| **12. Empty State** | • `CartDrawer` rỗng có icon, lời dẫn tinh tế và nút *"Khám Phá Thực Đơn"*.<br>• `/menu` lọc không khớp có nút *"Xóa bộ lọc"*.<br>• Admin có `AppEmptyState` đồng nhất. | Trên trang `/store-settings` khi API lỗi `500`, form hiển thị các ô trống giống như "chưa nhập cấu hình" thay vì hiển thị màn hình chặn lỗi (`Blocking Error State`). |
| **13. Error State** | Form đặt bàn, liên hệ và CRUD có thông báo lỗi tiếng Việt rõ ràng dưới từng ô (`.field-error`) hoặc qua Toast/SnackBar. | **`[UX-ERR-01]` Bẫy mất dữ liệu nghiêm trọng tại `/store-settings`:** Khi `GET /api/settings` trả `500`, SnackBar đỏ hiện thoáng qua rồi tắt, các ô input rỗng nhưng **nút `"Lưu thay đổi"` vẫn sáng cho phép bấm** — nếu Admin bấm Lưu sẽ ghi đè trắng thông tin cửa hàng! |
| **14. Thông báo (`Toast`)** | `ToastContext` (Customer) và `SnackBar` (Admin) phản hồi rõ các thao tác thêm món, áp mã giảm giá, kết quả gửi form. | Khi khách đang giữ món trong giỏ mà Admin đổi giá qua WebSocket, không có thông báo nhắc khách rằng đơn giá trong giỏ đã thay đổi. |
| **15. Animation** | Easing `cubic-bezier(0.22, 1, 0.36, 1)` rất sang trọng, tuân thủ tốt `@media (prefers-reduced-motion: reduce)` (`global.css#L599`, `BrandPreloader#L10`, `CustomCursor#L15`). | 1. **`CustomCursor.tsx` (`#L66-L77`) chạy vòng lặp `requestAnimationFrame` vô tận 60fps** ngay cả khi chuột đứng yên, gây tốn GPU/pin laptop.<br>2. **`SmoothScrollAndOrb.tsx` (`#L110`) chặn sự kiện `wheel` (`passive: false`)** và gọi `getComputedStyle` duyệt ngược cây DOM trên mỗi nấc lăn chuột, dễ gây khựng cuộn trên máy cấu hình trung bình. |
| **18. Khả năng truy cập (`Accessibility`)** | • Customer Web có `<html lang="vi">`, cho phép zoom, ảnh có `alt` tiếng Việt chuẩn, mỗi trang đúng 1 thẻ `<h1>`. | 1. **Admin Flutter (`:8083`) tắt cây trợ năng mặc định** (`0` node `flt-semantics`), đặt sai `<html lang="en-US">` và khóa zoom `maximum-scale=1.0, user-scalable=no` (vi phạm WCAG 1.4.4).<br>2. **Customer Web (`:8084`)** thiếu `<label>` / `aria-label` trên ô ghi chú món trong `CartDrawer` và 3 ô đầu trang `/contact`, đồng thời thiếu **Focus Trap** giữ tiêu điểm bàn phím bên trong `DishDetailModal` & `CartDrawer`. |


---

<!-- Nguồn thành phần 2/4: RESPONSIVE_TEST_REPORT.md -->

# RESPONSIVE TEST REPORT — BÁO CÁO KIỂM THỬ ĐA KÍCH THƯỚC MÀN HÌNH (GIAI ĐOẠN 10)

> [!IMPORTANT]
> Toàn bộ 5 mốc khung nhìn yêu cầu (**Desktop `1440×900`**, **Laptop `1280×800`**, **Tablet `768×1024`**, **Mobile `390×844`**, **Mobile nhỏ `360×800`**) đã được mở và đo đạc trực tiếp trên trình duyệt thực tế cho cả **Customer Website (`http://localhost:8084`)** và **Admin & POS Dashboard (`http://localhost:8083`)**.

---

## 1. Hệ thống Breakpoint Hiện tại trong Mã nguồn

- **Customer Website ([responsive.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/responsive.css)):**
  - `> 1080px`: Desktop đầy đủ (`--header-h: 82px`, thanh nav ngang 5 mục, nút CTA Đặt bàn, Custom Cursor).
  - `<= 1080px`: Tablet ngang / Laptop gọn (`--header-h: 74px`, ẩn nav ngang sang nút rèm `MENU`).
  - `<= 820px`: Xuất hiện thanh nổi đáy `MobileBottomDock` (`5` nút), ép `.field-input` lên `16px`.
  - `<= 640px`: Mobile gọn (`--header-h: 66px`, ẩn phụ đề logo `.brand-crest__sub`, cuộn ngang `.menu-subfilters`, lưới giờ `.time-slots-grid` 3 cột).
  - **Khoảng trống thiếu hụt:** Không có breakpoint riêng cho **Mobile nhỏ `<= 375px` / `360px`**!
- **Admin & POS Dashboard ([design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L17-L25)):**
  - `mobile < 680px` | `tablet: 680px – 899px` | `desktop >= 900px` | `wideDesktop >= 1120px`.
  - **Sai lầm kiến trúc:** Widget `AppResponsiveLayout` ([app_responsive_layout.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/common/app_responsive_layout.dart#L19-L21)) đo theo `LayoutBuilder.constraints.maxWidth` **sau khi đã trừ `272px` của Sidebar**, làm mọi màn hình Laptop `1280px` bị tụt xuống chiều rộng nội dung `1008px` (`< 1120px`)!

---

## 2. Ma trận Kết quả Kiểm thử 5 Khung nhìn — Customer Website (`http://localhost:8084`)

| Trang / Thành phần | Desktop `1440×900` | Laptop `1280×800` | Tablet `768×1024` | Mobile `390×844` | Mobile nhỏ `360×800` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Trang chủ (`/`)** | **PASS:** `0` tràn ngang; Header `82px`, đủ 5 mục nav (`x=443..975`), Hero 2 cột cân đối. | **PASS:** `0` tràn ngang; đủ 5 mục nav (`x=363..895`), không chèn ép. | **PASS (Nhẹ):** Nav chuyển sang nút `MENU`, xuất hiện `MobileBottomDock` đáy trang; 1 phần tử trang trí âm nhẹ `x=-9px` đã được `overflow-x: clip` chặn cuộn ngang. | **PASS:** `0` tràn ngang; Header `66px`, các khối xếp chồng 1 cột mượt mà. | **PARTIAL:** Không tràn trang, nhưng `20` phần tử tương tác cao `< 44px` và chữ dock chỉ `10.88px`. |
| **Thực đơn (`/menu`)** | **PASS:** Toàn bộ chip lọc giá & nhóm món hiển thị gọn không cần cuộn ngang. | **PARTIAL:** 2 chip danh mục cuối (`Trái cây`, `bơ`) tràn vào vùng cuộn ngang ẩn (`x=1239..1382`) không có mũi tên báo hiệu còn danh mục. | **PARTIAL:** 5 chip danh mục nằm khuất bên phải thanh cuộn ngang không có chỉ báo gradient/mũi tên. | **PARTIAL:** Ô tìm kiếm cao chỉ `26px`; 10 chip lọc nằm trong dải cuộn ngang. | **FAIL NHẸ:** Nhãn `"LỌC GIÁ:"` bị gãy làm 2 dòng cạnh dải chip; thanh lọc sticky che khuất một phần thẻ món khi cuộn. |
| **`DishDetailModal`** | **PASS:** Drawer phải `540px`, ảnh `16:10` sắc nét. | **PASS:** Drawer phải `540px` cân đối. | **PASS:** Drawer `540px` trên nền mờ `768px`. | **PARTIAL:** Toàn màn hình `390px`, nút `-`/`+` chỉ **`15×15px`**. | **PARTIAL:** Toàn màn hình `353×800`, không tràn chữ, nhưng nút `-`/`+` **`15×15px`** rất khó bấm. |
| **`CartDrawer`** | **PASS:** Drawer `520px`, bố cục thoáng. | **PASS:** Drawer `520px` hiển thị đủ. | **PASS:** Drawer `520px` rõ ràng. | **FAIL TOUCH:** Nút `-`/`+` **`13×13px`**, nút xóa **`15×58px`**, ô note `12.48px` gây zoom iOS. | **FAIL LAYOUT & TOUCH:** Huy hiệu dọc `"GIỎ MÓN"` đè lên dòng chữ `"TASTING TRAY & ORDERING"`; nút đóng bị ép còn `29×36px`; nút `-`/`+` `13×13px`. |
| **Đặt bàn (`/reservation`)** | **PASS:** Bố cục 2 cột (Form 3 bước + Thẻ tóm tắt sticky bên phải). | **PASS:** Hiển thị 2 cột rõ ràng. | **PASS:** Chuyển sang 1 cột dọc hợp lý. | **PASS:** Nút chuyển chế độ *Đặt bàn mới / Tra cứu* nằm gọn trên 1 dòng (`39px`). | **FAIL (3 lỗi):**<br>1. Tab *Đặt bàn / Tra cứu* bị gãy thành 2 dòng (`60px`).<br>2. Lưới 3 cột giờ (`84×67px`) làm gãy chữ `"Hoàng | hôn"`.<br>3. `MobileBottomDock` + nút `↑` **đè chồng lên nút `"XÁC NHẬN ĐẶT BÀN NGAY"`**! |
| **Giới thiệu (`/about`) & Liên hệ (`/contact`)** | **PASS:** Bố cục tạp chí và bản đồ SVG Quận 1 hiển thị sắc nét. | **PASS:** Tỷ lệ ảnh và bản đồ chuẩn. | **PASS:** Co giãn 1 cột mượt mà. | **PARTIAL (`/contact`):** Link chỉ đường & SĐT/Email cao chỉ **`19px`** (`< 44px`). | **PARTIAL (`/contact`):** Không tràn khung, các link liên hệ cao `19px–38px`. |

---

## 3. Ma trận Kết quả Kiểm thử 5 Khung nhìn — Admin & POS Dashboard (`http://localhost:8083`)

| Trang Quản trị / POS | Desktop `1440×900` | Laptop `1280×800` | Tablet `768×1024` | Mobile `390×844` | Mobile nhỏ `360×800` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Đăng nhập (`/#/login`)** | **PASS:** Thẻ đôi căn giữa (Ảnh thương hiệu trái + Form phải). | **PASS:** Căn giữa đẹp, không tràn. | **PASS:** Thẻ đơn gọn gàng. | **PASS:** Thẻ đơn dễ nhập liệu. | **PASS:** Nút và ô nhập đủ chiều cao chuẩn `46–48px`. |
| **Tổng quan (`/#/dashboard`)** | **PASS:** Sidebar `272px` + 4 thẻ KPI ngang + biểu đồ cột & top món 2 cột. | **PASS:** Giữ đủ 4 thẻ KPI ngang, chữ rõ ràng. | **PASS:** Ẩn Sidebar sang Hamburger + Thanh đáy 5 tab (`Tổng quan`, `Bán POS`, `Mặt hàng`, `Bàn ăn`, `Menu`); lưới KPI `2×2`. | **PASS:** Lưới KPI `2×2`, bộ lọc ngày thu gọn thành dropdown. | **PASS:** Xếp chồng sạch sẽ, không cắt chữ. |
| **Bán hàng POS (`/#/layout`)** | **PASS:** Chia 3 vùng chuẩn POS (Sidebar + Lưới bàn/món 4 cột + Cột Hóa đơn trực tiếp). | **FAIL UX POS:** Cột Hóa đơn bên phải bị biến mất, sập thành 3 tab + thanh đáy `"Xem hóa đơn"` dù đang dùng màn hình Laptop! Chiều cao `800px` cắt danh sách Sidebar bên dưới mục `"Loại thuế"` và chip khu vực `"Bên ngoài"` bị cắt mép phải. | **PARTIAL:** Lưới bàn 4 cột quá hẹp làm cắt cụt tên bàn (`"Bàn Thượng Uyển..."`, `"Phòng Rượu..."` — mất số thứ tự bàn!). | **PARTIAL:** Lưới bàn 2 cột + thanh `"Xem hóa đơn"` xếp ngay trên thanh nav đáy 5 tab. | **PARTIAL:** Không tràn màn hình nhưng tên bàn 2 cột vẫn bị cắt mất mã số bàn ở cuối (`"Bàn Thượng U..."`, `"Phòng VIP Bor..."`). |
| **Điều phối Đặt bàn (`/#/reservations`)** | **PASS:** Danh sách lịch hẹn + bộ lọc trạng thái hiển thị đầy đủ. | **PASS:** Vừa khít khung nhìn. | **PASS:** Hamburger + 5 tab đáy, thẻ đặt bàn rõ ràng. | **PASS:** Danh sách thẻ dọc dễ thao tác. | **PASS:** Các nút *Duyệt*, *Nhận khách* tự xuống dòng gọn. |
| **Danh mục Món (`/#/products` & các trang `CrudPage`)** | **FAIL OVERFLOW:** Bảng `DataTable` quá nhiều cột làm **cắt mất cột `Tồn kho` (`"Còn 40..."`) và ẩn hoàn toàn cột nút `Sửa / Xóa` khỏi mép phải** ngay cả ở `1440px`! | **FAIL OVERFLOW:** Cắt mất cột `Tồn kho` và cột `Hành động` giống `1440px`. | **FAIL NGHIÊM TRỌNG:** Vẫn cố vẽ `DataTable` thay vì chuyển sang Card (`768 >= 680`), làm **cắt đôi ngay giữa chữ cột `Nhóm món` (`"Rượu Va..."`, `"Tráng M..."`)**, ẩn toàn bộ Giá bán, Giá vốn, Tồn kho và Hành động! | **PASS (!):** Nhờ `< 680px`, giao diện chuyển sang **Thẻ Sản phẩm dọc (Product Cards)** hiển thị đầy đủ 100% thông tin và nút Sửa/Xóa! | **PASS (!):** Thẻ Sản phẩm dọc hiển thị trọn vẹn, đẹp hơn cả bản Tablet `768px` và Desktop `1440px`! |
| **Cài đặt Cửa hàng (`/#/store-settings`)** | **FAIL API 500:** Hiện SnackBar lỗi `HTTP 500`, form rỗng nhưng vẫn cho bấm Lưu. | Giống `1440px` (Bố cục không tràn). | Bố cục 1 cột không tràn (vẫn lỗi dữ liệu `500`). | Bố cục 1 cột không tràn. | Nút `Tải lại` và `Lưu thay đổi` co giãn tốt, không tràn. |

---

## 4. Thống kê Định lượng Các Điểm Vi phạm Chuẩn Mobile Ergonomics (`390px` & `360px`)

1. **Tổng số vùng chạm dưới chuẩn `44×44 px` trên Customer Website:**
   - **Mức nghiêm trọng (`< 30 px` một chiều — dễ bấm trượt cao):**
     - Nút `-` / `+` số lượng trong `CartDrawer`: **`13 × 13 px`**.
     - Nút `-` / `+` số lượng trong `DishDetailModal`: **`15 × 15 px`**.
     - Nút xóa món (`Trash2`) trong `CartDrawer`: **`15 × 58 px`**.
     - Ô nhập tìm kiếm món ăn trên `/menu`: cao **`26 px`**.
     - Các liên kết điều hướng và hotline/email dưới `Footer` & `/contact`: cao **`18 – 22 px`**.
   - **Mức trung bình (`35 – 42 px` — hơi sát chuẩn `44 px`):**
     - Nút đóng `CartDrawer` (`29 × 36 px`), chip lọc giá (`cao 35 px`), chip ghi chú món (`cao 37 px`), nút Giỏ món / Menu trên Header & nút cuộn lên đầu trang (`38 × 38 px`).
2. **Xung đột Lớp nổi (`Fixed Layer Collision`) ở `360×800`:**
   - Trên màn hình ngắn `360×800`, phần chân trang có tới **2 lớp `position: fixed`** cùng hoạt động (`MobileBottomDock` cao `~58px` cách đáy `10px` + `ScrollTopOrb` `42×42px` nằm ở `bottom: 5.6rem`), chiếm mất **`~140px` chiều cao hiển thị dưới cùng** (~`17.5%` diện tích màn hình) và che khuất nút xác nhận cuối trang `/reservation`.


---

<!-- Nguồn thành phần 3/4: PERFORMANCE_REPORT.md -->

# PERFORMANCE REPORT — BÁO CÁO HIỆU NĂNG TẢI TRANG, HÌNH ẢNH & ANIMATION (GIAI ĐOẠN 10)

> [!IMPORTANT]
> Báo cáo này phân tích định lượng tốc độ tải trang, kích thước gói tài nguyên (Bundle Weights), cấu hình nén/cache HTTP, tối ưu hình ảnh và chi phí CPU/GPU của các hiệu ứng chuyển động trên **Customer Website (`APP-01 :8084`)** và **Admin & POS Dashboard (`APP-02 :8083`)** (Hạng mục #15, #16, #17).

---

## 1. Bảng Đối chiếu Quy mô Gói Tài nguyên & Mạng Giữa 2 Frontend (Hạng mục #16)

| Chỉ số Đo lường Thực tế | Customer Website (`:8084` — React 19 + Vite) | Admin & POS (`:8083` — Flutter Web CanvasKit) | Đánh giá Kỹ thuật |
| :--- | :--- | :--- | :--- |
| **Số lượng DOM Nodes trang đầu** | **`687` nodes** | **`16` nodes** (vẽ trên `<canvas>` WebGL) | `:8084` rất gọn (`< 1,500` chuẩn Lighthouse). |
| **Tổng số Request lần tải đầu** | **`33` requests** (`1` HTML, `2` CSS, `3` JS, `14` `.woff2` fonts, `10` ảnh Unsplash, `3` API JSON) | **`14` requests** ban đầu → tăng lên **`~50` requests** khi vào màn hình POS `/layout` | `:8084` tải quá nhiều biến thể font (14 tệp `.woff2`). |
| **Kích thước HTML + CSS nội bộ** | `index.html`: **`2.52 KB`**<br>`index-cDvfczjq.css`: **`13.71 KB`** (+ `~35.4 KB` `<style>` inline trong JS) | `index.html`: **`1.54 KB`** | Rất nhẹ. |
| **Kích thước Gói JavaScript (Uncompressed)** | • `index-CPFmzfEG.js`: **`320.73 KB`**<br>• `vendor-Dm2XVCt7.js`: **`50.87 KB`**<br>• `icons-Bw3THLDT.js`: **`17.02 KB`**<br>**Tổng JS nội bộ: `388.62 KB`** | • `flutter_bootstrap.js`: **`9.58 KB`**<br>• **`main.dart.js`: `3,552,860 Bytes` (`3.39 MB`!)**<br>• Cộng thêm tải ngoài `canvaskit.js` + `canvaskit.wasm` (`~1.5–2.5 MB`) từ `gstatic.com` | **CHÊNH LỆCH LỚN:** Gói khởi chạy của Admin/POS nặng gấp **>10 lần** Customer Website! |
| **Nén HTTP `gzip` trên Nginx** | **ĐÃ BẬT** ([customer-web/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/nginx.conf#L8-L11)) → giảm ~70% băng thông JS/CSS. | **CHƯA BẬT CHO JS!** ([frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf) bỏ quên `gzip on; gzip_types application/javascript`). | **`[PERF-CRIT-01]`:** Thu ngân phải tải nguyên **`3.39 MB` văn bản JS không nén**! |
| **Chiến lược Bộ nhớ đệm (`Cache-Control`)** | `public, immutable` (`30 ngày`) cho `/assets/*` có mã băm Vite. | **`no-store, no-cache, must-revalidate, max-age=0`** áp trực tiếp lên `main.dart.js` (`nginx.conf#L40-L43`)! | **`[PERF-CRIT-02]`:** Cấm trình duyệt cache tệp `3.39 MB` — mỗi lần F5 đều phải tải lại đủ `3.39 MB`! |
| **Độ trễ Phản hồi Backend API** | `/api/public/showcase`: `3.1 ms`<br>`/api/public/menu`: `4.3 ms`<br>`/api/public/tables`: `1.3 ms` | `/api/dashboard/summary`: `2.5 ms`<br>`/api/products`: `2.2 ms`<br>`/api/reservations`: `1.9 ms` | Tốc độ API nội bộ hiện rất nhanh (`< 5ms`), nhưng bị tuần tự hóa qua 1 kết nối MySQL đơn (`Db._tail`). |

---

## 2. Phân tích 5 Điểm Nghẽn Tốc độ Tải Trang (`[PERF-01]` → `[PERF-05]`)

1. **`[PERF-01]` (Critical — Admin POS `:8083`) — Tệp `main.dart.js` (`3.39 MB`) không bật `gzip` kết hợp `Cache-Control: no-store`:**
   - Trong [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L40-L43), để tránh lỗi cache Service Worker cũ, cấu hình đã đặt `no-store` cho cả `main.dart.js` mà lại không khai báo `gzip on; gzip_types application/javascript;`. Nếu bật `gzip` (giảm `3.39 MB` xuống chỉ còn `~850 KB`) và chỉ đặt `no-store` trên `index.html` + `flutter_bootstrap.js` kèm query hash phiên bản cho `main.dart.js`, tốc độ mở màn hình POS qua mạng Wi-Fi/4G sẽ tăng gấp **4 lần**.
2. **`[PERF-02]` (High — Admin POS `:8083`) — Phụ thuộc CDN ngoại mạng (`gstatic.com` & `fonts.gstatic.com`) làm POS không thể chạy Offline nội bộ:**
   - Bản build Flutter Web mặc định tải động `canvaskit.wasm` và 5 bộ font (`Roboto`, `Noto Sans`, `Noto Color Emoji`, ...) từ máy chủ Google lúc khởi chạy. Nếu nhà hàng bị đứt cáp Internet (trong khi mạng LAN nội bộ giữa máy thu ngân và máy chủ POS vẫn thông), **màn hình thu ngân POS sẽ treo trắng không thể khởi động để bán hàng hay tính tiền!**
3. **`[PERF-03]` (High — Customer Web `:8084`) — `BrandPreloader` tự khóa cứng màn hình `1,550 ms` bằng bộ đếm giả lập:**
   - Tại [BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx#L23-L35), màn hình rèm đen chặn toàn bộ trang chủ trong **1.55 giây** ở lần truy cập đầu tiên của mỗi phiên tab mới (`sessionStorage`), bất chấp toàn bộ HTML, JS và API JSON đã tải xong trong chưa đầy `150 ms`! Điều này trực tiếp kéo tụt điểm **LCP (Largest Contentful Paint)** và cảm nhận phản hồi tức thì của khách hàng.
4. **`[PERF-04]` (Medium — Customer Web `:8084`) — Chưa tách Code-Splitting (`React.lazy`) cho 5 Trang & Tải 14 biến thể Google Fonts:**
   - Toàn bộ 5 trang (`HomePage`, `MenuPage`, `ReservationPage`, `AboutPage`, `ContactPage`) được đóng gói chung vào 1 tệp `index-CPFmzfEG.js` (`320.7 KB`), khiến khách chỉ mở trang Đặt bàn vẫn phải tải và phân tích cú pháp mã nguồn của cả 4 trang còn lại.
   - Tệp [index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/index.html#L24-L27) yêu cầu 13 trọng lượng/kiểu nghiêng của 3 họ font từ Google Fonts (sinh ra **14 request `.woff2`**), làm chậm quá trình hiển thị chữ lần đầu.
5. **`[PERF-05]` (Medium — Inline `<style>` lặp lại trong Component React):**
   - Nhiều component (`BrandPreloader`, `CustomCursor`, `SmoothScrollAndOrb`, `Header`, `HomePage`, ...) chèn thẻ `<style>{...}</style>` trực tiếp bên trong JSX (`~36.3 KB` CSS sinh động trong DOM mỗi lần mount/unmount) thay vì gộp vào bundle CSS tĩnh để trình duyệt biên dịch một lần.

---

## 3. Kiểm toán Tối ưu Hình ảnh (Hạng mục #17)

1. **Tỷ lệ khung hình & Chống méo ảnh (`PASS`):**
   - Tất cả khung chứa ảnh trên Customer Web đều áp dụng `.luxury-img-wrap img { width: 100%; height: 100%; object-fit: cover; }` và `aspect-ratio` tường minh (`16/10`, `16/11`, `1/1`), giữ tỷ lệ ảnh món ăn chuẩn xác, **không có bất kỳ hình ảnh nào bị kéo giãn hay méo tỷ lệ** trên cả 5 kích thước màn hình.
2. **Thiếu `srcset` / `sizes` gây tải thừa dung lượng ảnh trên Mobile (`[IMG-01]`):**
   - Kiểm tra DOM xác nhận **`0 / 100%` thẻ `<img>`** trên toàn bộ `/`, `/menu`, `/about` có khai báo `srcset` hoặc `sizes`.
   - Mọi thẻ món ăn trên `/menu` (kích thước hiển thị thực tế chỉ `320×210 px` trên Mobile `360px` và `402×264 px` trên Desktop `1440px`) đều tải cứng ảnh gốc Unsplash độ phân giải **`w=1200&q=85`** (và ảnh nền Hero tải tới `w=2000`), lãng phí gấp **2.5 – 4 lần** băng thông di động của khách hàng!
3. **Thuộc tính `loading` / `decoding` & Fetch Priority chưa đồng nhất (`[IMG-02]`):**
   - Ảnh LCP quan trọng nhất trên Hero trang chủ (`/`, `photo-1558030006-450675393462`) chưa gắn `fetchpriority="high"` và `decoding="async"`, trong khi các ảnh thẻ món ăn trên `/menu` có `loading="lazy"` nhưng thiếu `decoding="async"` và thiếu thuộc tính `width`/`height` HTML nội tại.
4. **Ảnh tải lên nội bộ (`POST /uploads/image` — `[IMG-03]`):**
   - Backend chấp nhận ảnh tải lên tới `5 MB` và phục vụ nguyên gốc tại `/public/uploads/<name>` mà không tự nén sang định dạng `WebP`/`AVIF` hay sinh bản thu nhỏ (`thumbnail 480px`) cho danh sách thực đơn và lưới nút bán hàng POS (`/layout` phải tải toàn bộ ảnh gốc qua XHR để giải mã lên CanvasKit!).

---

## 4. Kiểm toán Hiệu năng Animation & Rủi ro Giật Lag (Hạng mục #15)

| Thành phần Animation | Vị trí Mã nguồn | Đánh giá FPS, CPU/GPU & Nguyên nhân Gây Lag Tiềm Ẩn |
| :--- | :--- | :--- |
| **Con trỏ chuột tùy biến (`CustomCursor`)** | [CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx#L66-L77) | **`[ANIM-01]` Vòng lặp `requestAnimationFrame` chạy vĩnh viễn 60–120fps:** Hàm `tick()` tự gọi lại `window.requestAnimationFrame(tick)` vô điều kiện suốt thời gian mở trang trên Desktop/Laptop, ghi đè `style.transform` liên tục kể cả khi người dùng không hề di chuyển chuột! Ngoài ra sự kiện `mousemove` gọi `.closest(...)` quét ngược DOM trên từng pixel di chuyển mà không dừng khi đứng yên. |
| **Bộ giảm chấn cuộn mượt (`SmoothScrollAndOrb`)** | [SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx#L48-L111) | **`[ANIM-02]` Chặn luồng cuộn gốc (`passive: false`) & Ép tính lại Style:** Đăng ký `window.addEventListener('wheel', onWheel, { passive: false })` buộc trình duyệt phải chờ luồng JS chính chạy vòng lặp `while` gọi `window.getComputedStyle(node)` trên mọi thẻ cha trước khi được phép cuộn khung hình, đồng thời gọi `setPct` re-render React liên tục khi cuộn! |
| **Lớp phủ hạt nhiễu toàn màn hình & Kính mờ (`backdrop-filter`)** | [global.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/global.css#L32-L41), [#L485](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/global.css#L485), `responsive.css#L29` | **`[ANIM-03]` Chi phí Compositing GPU trên Mobile:** Lớp `body::after` (`position: fixed; inset: 0; z-index: 9990` phủ `radial-gradient` lặp `18×18px` trên toàn màn hình) xếp chồng cùng nhiều lớp `backdrop-filter: blur(14px–18px)` (Header, Mobile Dock, Modal Backdrop, Modal Footer) làm tăng tải bộ nhớ đồ họa trên điện thoại tầm trung. |
| **Hiệu ứng xuất hiện khi cuộn (`Reveal` & `SplitLine`)** | [global.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/global.css#L380-L415), [#L599-L614](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/global.css#L599-L614) | **ĐẠT CHUẨN TỐT:** Chỉ animate hai thuộc tính GPU-accelerated (`transform: translate3d` và `opacity`), và tắt sạch hoàn toàn khi hệ điều hành bật chế độ giảm chuyển động (`prefers-reduced-motion: reduce`). *(Lưu ý nhỏ: nên gỡ `will-change: opacity, transform` sau khi `.reveal-block.is-visible` đã chạy xong để giải phóng bộ nhớ layer).* |


---

<!-- Nguồn thành phần 4/4: UI_IMPROVEMENT_PLAN.md -->

# UI IMPROVEMENT PLAN — KẾ HOẠCH CẢI TIẾN UX/UI, RESPONSIVE & HIỆU NĂNG (GIAI ĐOẠN 10)

> [!IMPORTANT]
> Kế hoạch này tổng hợp lộ trình khắc phục có thứ tự ưu tiên rõ ràng (`P0` → `P3`) cho toàn bộ các vấn đề giao diện, trải nghiệm, đa thiết bị, trợ năng và hiệu năng phát hiện ở Giai đoạn 10. Mỗi hạng mục chỉ rõ **Trang/Component**, **File mã nguồn**, **Vấn đề hiện tại** và **Giải pháp thiết kế/kỹ thuật cụ thể** để sẵn sàng triển khai ngay khi kết thúc giai đoạn Kiểm toán.

---

## 1. Sơ đồ Lộ trình Ưu tiên Cải tiến (`P0` → `P3`)

```mermaid
flowchart LR
    P0["P0: Khẩn cấp (Chặn mất dữ liệu,\nSửa nén Gzip 3.39MB & Vùng chạm Mobile)"] --> P1["P1: Cao (Sửa tràn bảng CRUD,\nBố cục POS 1280px & Tương phản WCAG)"]
    P1 --> P2["P2: Trung bình (Tối ưu luồng Gọi món,\nAnimation FPS & Responsive Images)"]
    P2 --> P3["P3: Tinh chỉnh Thương hiệu\n& Trợ năng Bàn phím / Screen Reader"]
```

---

## 2. Nhóm `P0` — Ưu tiên Khẩn cấp (An toàn Vận hành, Khả năng Nhấn trên Mobile & Tốc độ Cốt lõi)

| Mã | Ứng dụng & Thành phần | File Liên quan | Vấn đề Cụ thể Hiện tại | Giải pháp Cải tiến Đề xuất |
| :---: | :--- | :--- | :--- | :--- |
| **UI-P0-01** | **Admin — Cài đặt Cửa hàng (`/#/store-settings`)** | [store_settings_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/store_settings_page.dart) | Khi `GET /api/settings` lỗi `500`, form hiện các ô trống rỗng nhưng nút `"Lưu thay đổi"` vẫn cho phép bấm (nguy cơ xóa trắng thông tin nhà hàng). | Hiển thị `AppErrorState` toàn vùng kèm nút *"Thử tải lại"* và **khóa cứng (`disabled`) nút `"Lưu thay đổi"`** chừng nào dữ liệu cấu hình gốc chưa tải thành công (`200 OK`). |
| **UI-P0-02** | **Admin/POS — Nén & Cache Gói `main.dart.js` (`3.39 MB`)** | [frontend/nginx.conf](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/nginx.conf#L1-L44) | Thiếu `gzip on;` cho `application/javascript` và đặt `Cache-Control: no-store` trên `main.dart.js`, ép tải lại `3.39 MB` không nén mỗi lần mở POS. | Bật `gzip on; gzip_comp_level 6; gzip_types text/plain text/css application/json application/javascript application/wasm;` (giảm xuống `~850 KB`), chỉ giữ `no-store` trên `index.html` + `flutter_bootstrap.js` và đóng gói offline CanvasKit/Fonts cục bộ (`--no-web-resources-cdn`). |
| **UI-P0-03** | **Customer — Xung đột Lớp nổi che Nút Đặt bàn ở `360×800`** | [responsive.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/responsive.css#L16-L101), [ReservationPage.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/pages/ReservationPage.tsx) | `MobileBottomDock` + nút tròn `ScrollTopOrb` đè chồng lên nút `"XÁC NHẬN ĐẶT BÀN NGAY"` ở đáy trang `/reservation` trên màn hình `360px`. | Tăng `padding-bottom` của `.app-shell` trên `<= 820px` lên `calc(6.5rem + env(safe-area-inset-bottom))`, ẩn `ScrollTopOrb` khi người dùng đang cuộn tới `15%` cuối trang hoặc trên màn hình `< 480px`, và chuyển `.time-slots-grid` về `2` cột ở `@media (max-width: 380px)`. |
| **UI-P0-04** | **Customer — Phóng chuẩn Vùng chạm `44×44 px` & Chặn Auto-Zoom iOS trong Giỏ món** | [CartDrawer.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/CartDrawer.tsx#L155-L347), [DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx) | Nút `-`/`+` chỉ `13×13 px` (`CartDrawer`) và `15×15 px` (`DishDetailModal`), nút xóa rộng `15 px`, nút đóng bị bóp `29×36 px`, huy hiệu dọc đè chữ tiêu đề ở `360px`, và ô ghi chú `12.48px` gây zoom lệch khung trên iOS. | Đặt `min-width: 38px; min-height: 38px` (vùng chạm mở rộng `44px`) cho toàn bộ nút `-`, `+`, `Xóa`, `Đóng` (`flex-shrink: 0`); nâng cỡ chữ ô ghi chú món lên `16px` trên mobile kèm `aria-label`; ẩn huy hiệu dọc trang trí ở `< 420px`. |

---

## 3. Nhóm `P1` — Ưu tiên Cao (Sửa Cắt Bảng CRUD, Tối ưu Bố cục POS Thu ngân & Độ Tương phản WCAG)

| Mã | Ứng dụng & Thành phần | File Liên quan | Vấn đề Cụ thể Hiện tại | Giải pháp Cải tiến Đề xuất |
| :---: | :--- | :--- | :--- | :--- |
| **UI-P1-01** | **Admin — Cắt mất Cột `Tồn kho` & `Hành động` trên Bảng Sản phẩm (`1440px`, `1280px`, `768px`)** | [crud_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/crud_page.dart), [data_table_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/widgets/data_table_page.dart), [design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L18) | `DataTable` tràn mép phải ở cả `1440px` lẫn `1280px`, và cắt đôi giữa chữ ở `768px` (trong khi bản Card `< 680px` lại hiển thị đủ 100%). | 1. Nâng ngưỡng chuyển từ `DataTable` sang **Bento Card Grid (2 cột trên Tablet)** từ `680px` lên **`1024px`**.<br>2. Trên Desktop `>= 1024px`, gộp `Mã món + Tên món` vào 1 cột chính co giãn (`Expanded`) và ghim cố định cột `Hành động (Sửa/Xóa)` bên phải (`Sticky Right Action Column`) để không bao giờ bị đẩy khuất! |
| **UI-P1-02** | **POS — Khôi phục Khung Hóa đơn Song song trên Laptop `1280×800` & Hiển thị Số Bàn Rõ ràng** | [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L86), [sale_layout_page.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/pages/sale_layout_page.dart) | Ở `1280×800`, Sidebar chiếm cứng `272px` làm phần POS còn `1008px` bị sập mất cột Hóa đơn sang tab ẩn; tên bàn dài bị cắt mất số bàn ở cuối (`"Bàn Thượng U..."`). | 1. Bổ sung chế độ **Thu gọn Sidebar thành Navigation Rail `68px`** khi vào màn hình bán hàng `/layout` (nhường lại `1212px` cho POS 3 cột song song trên Laptop `1280px`!).<br>2. Tách mã số bàn (`G-01`, `N-02`, `VIP 01`) thành **Huy hiệu chữ to đặt góc trên thẻ bàn** thay vì để ở cuối chuỗi bị cắt `ellipsis`. |
| **UI-P1-03** | **Cả 2 App — Đạt chuẩn Độ Tương phản Màu WCAG AA (`>= 4.5 : 1`) & Cỡ chữ Tối thiểu `>= 12px`** | [design_tokens.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/core/design_tokens.dart#L41), [tokens.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/tokens.css#L36), [responsive.css](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/styles/responsive.css#L43) | • Nút xanh Admin `#059669` + chữ trắng `#FFFFFF` chỉ đạt `3.77:1`.<br>• Chữ mờ Customer `#8C8073` trên `#211C19` đạt `4.15:1` và 18 selector chữ `< 12px` (`9.9px–11.8px`). | • Đổi nền nút CTA chính của Admin sang `AppColors.primaryDark` (`#047857`, tương phản **`5.48 : 1` — đạt chuẩn AA**).<br>• Sáng hóa `--text-muted` trên nền tối lên `#9E9183` (`>= 5.1 : 1`) và nâng sàn cỡ chữ tối thiểu trên Mobile lên `0.75rem` (`12px`). |

---

## 4. Nhóm `P2` — Ưu tiên Trung bình (Giảm Ma sát Gọi món, Tối ưu FPS Animation & Băng thông Ảnh)

1. **Giảm số thao tác đóng/mở khi chọn nhiều món (`[DishDetailModal.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/menu/DishDetailModal.tsx#L86-L87)`):**
   - Khi bấm *"Thêm vào khay"* từ `DishDetailModal`, chỉ đóng modal món ăn và hiển thị Toast thông báo nổi kèm nút phụ *"Xem khay món →"* (hoặc hiệu ứng rung nhẹ số lượng trên icon Giỏ món), **không tự động bung `CartDrawer` che mất thực đơn**.
   - Sửa pill mã đơn `KH-...` trên [Header.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/layout/Header.tsx#L178-L185) gọi trực tiếp `openCart()` để mở ngay thẻ theo dõi đơn đang phục vụ.
   - Bổ sung chiều cao ô tìm kiếm trên `/menu` lên `44px` kèm nút `×` xóa nhanh từ khóa và vệt mờ chỉ báo cuộn ngang trên thanh danh mục.
2. **Loại bỏ Độ trễ Chờ Giả lập & Giải phóng CPU/GPU Animation:**
   - **[BrandPreloader.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/BrandPreloader.tsx):** Bỏ bộ hẹn giờ cứng `1,550 ms`; đóng màn rèm ngay khi `StoreContext.loading === false` (hoặc tối đa `400 ms`), cải thiện tức thì LCP trang chủ.
   - **[CustomCursor.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/CustomCursor.tsx#L66-L77):** Tự động tạm dừng (`cancelAnimationFrame`) khi khoảng cách `|mouseX - ringX| < 0.15` và chỉ đánh thức lại khi có sự kiện `mousemove` mới (`0%` CPU khi chuột nghỉ).
   - **[SmoothScrollAndOrb.tsx](file:///Users/aigen/Downloads/bai_thu-main/myapp/customer-web/src/components/motion/SmoothScrollAndOrb.tsx#L77-L111):** Gỡ bỏ bộ chặn `wheel` `passive: false` để trả lại độ mượt cuộn phần cứng `120Hz` nguyên bản của trình duyệt, đồng thời cập nhật vòng tròn tiến độ SVG qua `ref.style.strokeDashoffset` trực tiếp thay vì gọi `setPct` re-render React.
   - **Code-Splitting:** Tách `React.lazy()` cho `/menu`, `/reservation`, `/about`, `/contact` và rút gọn Google Fonts từ 14 tệp `.woff2` xuống `5–6` trọng lượng thiết yếu.
3. **Tối ưu Hình ảnh Đa Độ phân giải (`Responsive Images`):**
   - Viết hàm helper sinh tự động `srcset` (`400w`, `800w`, `1200w`) và `sizes="(max-width: 640px) 92vw, (max-width: 1080px) 46vw, 400px"` cho các URL ảnh Unsplash, gắn `fetchpriority="high"` cho ảnh Hero LCP và nén tự động ảnh upload nội bộ sang `WebP` (kèm bản thumbnail `480px`).

---

## 5. Nhóm `P3` — Đồng bộ Thương hiệu & Trợ năng Toàn diện (Accessibility & Brand Cohesion)

1. **Đồng bộ Nhận diện Thương hiệu *"L'Âme & Lửa"* sang Admin & POS Dashboard (`APP-02`):**
   - Nạp động `store_name` từ `/api/public/store` lên tiêu đề Sidebar của [app_shell.dart](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/lib/shell/app_shell.dart#L133) và `<title>` trình duyệt thay cho chuỗi cứng `"Restaurant POS"`; bổ sung tùy chọn bảng màu *Warm Charcoal & Brass* hài hòa với không gian nhà hàng cao cấp.
2. **Hoàn thiện Chuẩn Trợ năng Cơ bản (WCAG 2.1 Level A/AA):**
   - **Trên Admin Flutter (`:8083`):** Đặt `<html lang="vi">` trong [web/index.html](file:///Users/aigen/Downloads/bai_thu-main/myapp/frontend/web/index.html#L2), không khóa `user-scalable=no`, và kích hoạt `SemanticsBinding.instance.ensureSemantics()` để hỗ trợ điều hướng bàn phím & trình đọc màn hình.
   - **Trên Customer React (`:8084`):** Gắn đầy đủ `id` / `htmlFor` / `aria-label` cho các ô nhập trên `ContactPage.tsx` và `CartDrawer.tsx`, bổ sung kiểu viền `:focus-visible` màu vàng đồng rõ nét cho mọi `<button>` / `<a>`, và cài đặt **Focus Trap** giữ vòng lặp phím `Tab` bên trong `DishDetailModal` & `CartDrawer` khi đang mở.


---
