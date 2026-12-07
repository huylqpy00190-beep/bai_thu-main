# 🍽️ Hướng Dẫn Sử Dụng Hệ Thống Quản Lý & Bán Hàng Nhà Hàng (Restaurant POS)

**Restaurant POS** là hệ thống **Gọi món tại bàn cho Thực khách** kết hợp **Thu ngân POS & Quản trị nhà hàng toàn diện**, được thiết kế đồng nhất theo phong cách **Minimalist Light Bento & Botanical Emerald** hoạt động mượt mà trên **Điện thoại (iOS / Android)**, **Máy tính bảng (Tablet)** và **Trình duyệt Web / Máy tính để bàn**.

Tài liệu này hướng dẫn chi tiết từng bước sử dụng phiên bản hiện tại của ứng dụng dành cho **Khách hàng**, **Thu ngân / Phục vụ**, **Quản lý / Chủ quán** và **Kỹ thuật viên cài đặt**.

---

## 📌 Mục lục nhanh

1. [Tổng quan Cổng chào & 2 không gian sử dụng](#1-tổng-quan-cổng-chào--2-không-gian-sử-dụng)
2. [Hướng dẫn dành cho Khách hàng gọi món tại bàn](#2-hướng-dẫn-dành-cho-khách-hàng-gọi-món-tại-bàn)
3. [Hướng dẫn dành cho Thu ngân & Phục vụ (Bán hàng POS)](#3-hướng-dẫn-dành-cho-thu-ngân--phục-vụ-bán-hàng-pos)
4. [Hướng dẫn dành cho Quản lý & Chủ quán](#4-hướng-dẫn-dành-cho-quản-lý--chủ-quán)
5. [Hướng dẫn cài đặt & khởi chạy hệ thống](#5-hướng-dẫn-cài-đặt--khởi-chạy-hệ-thống)
6. [Câu hỏi & Xử lý tình huống thường gặp](#6-câu-hỏi--xử-lý-tình-huống-thường-gặp)

---

## 1. Tổng quan Cổng chào & 2 không gian sử dụng

Khi truy cập ứng dụng (trên App điện thoại hoặc trên Web tại `http://localhost:8083`), bạn sẽ thấy **Cổng chào thông minh** tự động thích ứng theo kích thước màn hình:

- **Hiển thị thông tin trực tiếp của quán**: Tên quán, địa chỉ, trạng thái `Mở cửa` / `Tạm nghỉ`, số hotline hỗ trợ và **số lượng bàn đang trống theo thời gian thực** (ví dụ: `3/3 bàn trống`).
- **Chỉ hiển thị dữ liệu thật của quán**:
  - Nếu quán đang có món mở bán (`Tồn kho > 0`), cổng chào hiển thị mục **Món đang phục vụ** để khách chạm mở đặt ngay.
  - Nếu quán tạm thời chưa có món còn hàng, trên **Điện thoại** mục này sẽ tự ẩn gọn; trên **Máy tính/Web** sẽ hiển thị **Sơ đồ bàn trực tiếp tại quán** (`Bàn trống` / `Đang phục vụ`) — tuyệt đối không gợi ý món ảo mà quán không có.
- **Phân tách rõ 2 luồng người dùng**:

| Không gian | Dành cho ai? | Đăng nhập? | Lối vào trên Cổng chào |
|---|---|---|---|
| **Thực đơn & Đặt món** (`/customer`) | Thực khách ngồi tại bàn | **Không cần tài khoản** | Nút xanh **`Xem Thực đơn & Đặt món`** (hoặc chạm vào thẻ thực đơn / sơ đồ bàn). |
| **Quầy POS & Quản trị** (`/login` → `/dashboard` hoặc `/layout`) | Thu ngân, Phục vụ, Quản lý, Chủ quán | **Bắt buộc đăng nhập** *(tài khoản nội bộ)* | Nút tối màu **`Đăng nhập Nhân viên`** / **`Đăng nhập`** *(nếu máy đã đăng nhập sẵn sẽ hiện tên nhân viên & nút **`Mở POS` / `Vào không gian POS`**)*. |

> 🔒 **Quy tắc bảo mật nội bộ:** Màn hình đăng nhập nhân viên (`/login`) **không có chức năng tự đăng ký công khai**. Chỉ **Quản trị viên (`ADMIN`)** mới có quyền tạo, phân quyền hoặc khóa tài khoản nhân sự trong mục **Nhân viên**.

---

## 2. Hướng dẫn dành cho Khách hàng gọi món tại bàn

Thực khách mở trang **Thực đơn & Đặt món** trên điện thoại cá nhân hoặc máy tính bảng tại bàn và thực hiện theo **4 bước**:

### Bước 1: Chọn đúng bàn đang ngồi
1. Nhấn nút **`Chọn bàn`** ở thanh trên cùng (hoặc khung **`Chạm để chọn số bàn đang ngồi *`** trong giỏ hàng).
2. Bảng **Chọn bàn đang ngồi** hiển thị trực quan từng bàn theo khu vực:
   - 🟢 **Bàn trống**: Chạm để chọn ngay.
   - 🔴 **Đang có khách** / 🟡 **Đã đặt trước**: Tự động khóa chọn để khách không gửi nhầm đơn vào bàn đang ngồi của người khác.

### Bước 2: Xem thực đơn, tìm kiếm & kiểm tra tồn kho
- **Tìm nhanh**: Nhập tên món vào ô *Tìm nhanh tên món ăn, đồ uống...* ở phía trên.
- **Lọc theo nhóm món**:
  - Trên **Điện thoại**: Chạm nút lọc danh mục để chọn nhóm món gọn gàng.
  - Trên **Máy tính / Tablet**: Chạm trực tiếp vào các thẻ nhóm món trên thanh ngang (*Tất cả*, *Đồ ăn*, *Đồ uống*...).
- **Xem chi tiết món**: Chạm vào hình ảnh hoặc tên món để xem ảnh lớn, mô tả chi tiết và giá bán.
- **Tự động kiểm soát số lượng tồn kho**:
  - Món còn hàng hiển thị nhãn **`Còn X`** và tự giới hạn nút **`+`** không vượt quá số phần hiện có trong kho.
  - Món đã hết (`Tồn kho = 0`) hiển thị nhãn **`Hết hàng`** và khóa nút thêm vào giỏ.

### Bước 3: Chỉnh giỏ hàng, Chọn mã giảm giá & Ghi chú khẩu vị riêng
1. Bấm **`+ Thêm`** trên món muốn gọi và dùng **`-` / `+`** để tăng giảm số lượng.
2. Mở **Giỏ hàng** (thanh nổi dưới đáy màn hình trên điện thoại, hoặc cột bên phải trên máy tính):
   - Nhấn biểu tượng **ghi chú cạnh từng món** để dặn bếp / pha chế khẩu vị riêng: hệ thống tự động lọc đúng ghi chú theo **Đồ ăn** (*Ít cay*, *Không hành*, *Chín kỹ*...) hoặc **Đồ uống** (*Ít đá*, *Không đá*, *Ít đường*...) và cho phép **chạm chọn gộp nhiều khẩu vị cùng lúc** hoặc tự nhập thêm.
   - **Chọn nhanh Mã giảm giá / Ưu đãi**: Chạm trực tiếp vào thẻ gợi ý mã ưu đãi sẵn có của quán (ví dụ: **`Mã 3 (-5.000 đ)`**) hoặc bấm **`Chọn mã giảm giá`** để mở danh sách toàn bộ ưu đãi / tự nhập mã. Số tiền giảm sẽ được trừ trực tiếp vào **Tổng cộng** ngay tức thì.
   - Có thể nhập thêm *Tên khách hàng*, *Số điện thoại* (tùy chọn) và *Ghi chú chung cho bếp / thu ngân*.

### Bước 4: Gửi yêu cầu & Nhận mã đơn riêng tư
- Kiểm tra *Tạm tính*, *Thuế VAT (nếu có)*, *Tổng cộng* rồi bấm **`Gửi yêu cầu gọi món`**.
- Hệ thống tạo ngay **Mã đơn ngắn gọn 4 chữ số** (ví dụ: `KH-1336`) và hiển thị khung tóm tắt ở đầu trang gồm:
  - **Mã đơn** (`KH-xxxx`)
  - **Danh sách món & số lượng** (ví dụ: `Táo đỏ x2`)
  - **Tổng đơn**
- Nếu khách đóng khung tóm tắt, chỉ cần bấm biểu tượng **Hóa đơn (Đơn của bạn)** ở góc trên bên phải để xem lại.
- 🛡️ **Bảo mật mã đơn giữa các khách hàng**: Mỗi thiết bị / mỗi tab trình duyệt được cấp một khóa phiên độc lập (`client_token`). **Mã đơn của khách nào chỉ hiển thị trên đúng thiết bị/tab của khách đó** — người khác mở trang thực đơn trên điện thoại khác hoặc mở tab trình duyệt mới sẽ không thể nhìn thấy hay tra cứu được đơn hàng này.

---

## 3. Hướng dẫn dành cho Thu ngân & Phục vụ (Bán hàng POS)

Sau khi đăng nhập, nhân viên sử dụng thanh điều hướng để làm việc:
- **Trên Điện thoại**: Thanh 5 mục dưới đáy gồm **`Tổng quan`** *(với Quản lý/Admin)*, **`Bán POS`**, **`Mặt hàng`**, **`Bàn ăn`** và **`Menu`** (thanh đáy tự động ẩn khi bàn phím bật lên để không che nút bấm). Góc trên bên phải có biểu tượng **Cửa hàng** (mở xem nhanh trang Khách hàng) và nút **Đăng xuất**.
- **Trên Máy tính / Tablet ngang**: Thanh menu dọc cố định bên trái hiển thị đầy đủ tất cả phân hệ.

### 3.1. Bố cục màn hình Bán POS (`/layout`)
- **Trên Điện thoại**: Chia thành **3 tab gọn gàng** dễ bấm bằng một tay:
  1. **`Bàn`**: Sơ đồ bàn theo khu vực, bộ lọc trạng thái bàn. Khi có khách vừa gửi đơn từ bàn, bàn đó sẽ nổi bật cảnh báo **`Đơn khách mới!`**.
  2. **`Chọn món`**: Tìm món, lọc nhóm món và bấm chọn nhanh; thanh **`Xem hóa đơn`** nổi ở cuối màn hình kèm tổng tiền tạm tính.
  3. **`Đơn`**: Xem danh sách các đơn hàng trong ca.
- **Trên Máy tính**: Hiển thị đồng thời 3 cột (*Sơ đồ bàn – Thực đơn chọn món – Hóa đơn thanh toán*) và tự động đồng bộ tức thì qua WebSocket.

### 3.2. Nhận đơn khách tại bàn & Gọi thêm món (Không bị lỗi trùng bàn)
Khi bàn đang có khách ngồi muốn gọi thêm món mới:
1. Chạm chọn bàn đó ở khu vực **Sơ đồ bàn** (trạng thái *Đang có khách*).
2. Chọn thêm các món khách vừa gọi bổ sung từ thực đơn.
3. Mở **Hóa đơn** của bàn:
   - Khung **`ĐƠN ĐANG PHỤC VỤ TẠI BÀN`**: Hiển thị rõ mã đơn (ví dụ `KH-1336`) và các món đã lưu trước đó.
   - Khung **`MÓN GỌI THÊM (CHƯA LƯU)`**: Hiển thị các món vừa chọn thêm và ô ghi chú cho lượt gọi mới.
4. Nhấn **`Lưu đơn`**: Hệ thống tự động cộng dồn món gọi thêm vào bàn đang phục vụ.

### 3.3. Áp dụng Mã giảm giá, Thanh toán & Tự động mở trống bàn
1. Chọn bàn cần tính tiền → mở **Hóa đơn**:
   - Nếu muốn áp mã giảm giá tại quầy (cho khách chưa chọn mã lúc đặt), chạm vào mục **`Chọn mã giảm giá`** hoặc thẻ mã gợi ý ngay phía trên dòng **`TỔNG THANH TOÁN`** để trừ tiền tự động.
2. Nhấn **`Thanh toán`** → chọn hình thức thanh toán (*Tiền mặt*, *Chuyển khoản*, *Thẻ*...) và nhấn **`Xác nhận thu tiền`**.
3. Ngay khi thanh toán thành công:
   - Hóa đơn chuyển sang trạng thái **Hoàn tất**.
   - Bàn tự động chuyển về trạng thái **Bàn trống** trên cả máy thu ngân lẫn trang gọi món của khách hàng.

### 3.4. Tùy chỉnh bố trí nút bán nhanh
- Nhấn biểu tượng **Bố trí nút bán** trên thanh công cụ màn hình **Bán POS** để ghim món bán chạy lên đầu hoặc gán màu sắc nhận diện nhanh cho thu ngân.

---

## 4. Hướng dẫn dành cho Quản lý & Chủ quán

Trên điện thoại, chạm tab **`Menu`** (`☰`) ở góc dưới bên phải (hoặc nút `☰` góc trên bên trái) để mở toàn bộ danh mục quản trị.

### 4.1. Thứ tự thiết lập dữ liệu chuẩn cho quán mới
Để các ô chọn danh sách liên kết luôn có sẵn dữ liệu, bạn hãy thiết lập theo thứ tự **4 bước** sau:

```text
Bước 1: Khu vực (/areas)          ──►  Quản lý bàn (/tables)
Bước 2: Loại thuế (/tax-rates)    ──►  Nhóm hàng (/categories)
Bước 3: Mặt hàng (/products)      ──►  Nhập Tên món, Hình ảnh, Nhóm món, Giá bán, Giá vốn, Tồn kho
Bước 4: Tiện ích bán hàng         ──►  Ghi chú món ăn, Gia vị, Giờ vàng, Mã giảm giá, Hình thức thanh toán
```

### 4.2. Thêm Hình ảnh món ăn & Kiểm soát Tồn kho (`Mặt hàng`)
1. Vào **`Mặt hàng`** → nhấn **`Thêm mới`** (hoặc biểu tượng **Chỉnh sửa** trên món hiện có).
2. Tại phần **Hình ảnh món ăn (hiển thị cho khách hàng)**, bạn có thể:
   - Nhấn **`Chọn ảnh từ máy`** (hoặc chạm trực tiếp vào khung ảnh trống) để chọn hình ảnh có sẵn trong máy tính hoặc thư viện ảnh điện thoại — hệ thống tự động nén tối ưu và tải lên máy chủ để hiển thị cho khách hàng trên mọi thiết bị.
   - Nhấn **`Chọn ảnh mẫu`** để chọn nhanh từ thư viện ảnh ẩm thực sắc nét có sẵn.
   - Sao chép địa chỉ ảnh món ăn của quán rồi nhấn **`Dán link ảnh`** (hoặc nhập trực tiếp vào ô *Đường dẫn hình ảnh (URL)*) — khung xem trước sẽ hiển thị ảnh ngay lập tức.
   - Nhấn **`Xóa ảnh`** nếu muốn gỡ hoặc đổi ảnh khác.
3. Nhập **`Giá bán`**, **`Giá vốn`** và **`Tồn kho`**:
   - Khi `Tồn kho > 0`: Món ăn tự động mở bán trên trang Khách hàng và xuất hiện ở mục *Món đang phục vụ* ngoài Cổng chào.
   - Khi `Tồn kho = 0`: Món ăn tự động khóa nút đặt và hiện nhãn `Hết hàng` phía khách để tránh nhận đơn quá số lượng thực tế.

### 4.3. Thiết lập Ghi chú món ăn & Khuyến mãi (`Ghi chú món ăn`, `Giờ vàng`, `Mã giảm giá`)
- **Ghi chú món ăn (`Menu → Ghi chú món ăn`)**:
  - Hỗ trợ **10 thẻ gợi ý mẫu nhanh F&B** (*Ít đá*, *Không đá*, *Ít đường (50%)*, *Không đường*, *Ít cay*, *Không hành*, *Để riêng nước sốt*, *Chín kỹ*, *Mang lên trước*, *Đóng gói mang về*) — chạm 1 lần tự điền nội dung và tự chọn phạm vi tương ứng.
  - Cấu hình **Áp dụng cho** (*Tất cả món ăn & đồ uống*, *Chỉ Đồ ăn*, *Chỉ Đồ uống*, *Chỉ Món khác*), **Nhóm hàng riêng** (tùy chọn — nếu gán vào nhóm cha như *Trái cây* sẽ tự động áp dụng cho cả các nhóm con) và **Trạng thái** (*Đang sử dụng* / *Tạm ẩn*).
  - Đồng bộ chọn gộp nhiều khẩu vị cùng lúc trên cả **Giỏ hàng Khách hàng** lẫn **Hóa đơn Bán POS**.
- **Giờ vàng (`Menu → Giờ vàng`)**:
  - Nhập *Tên chương trình*.
  - Bấm biểu tượng **Đồng hồ** ở ô *Giờ bắt đầu* và *Giờ kết thúc* để chọn giờ trực quan (ví dụ `15:00` đến `17:00`).
  - Chạm chọn các thứ áp dụng bằng nút **`T2`, `T3`, `T4`, `T5`, `T6`, `T7`, `CN`** và nhập *Mức giảm (%)*.
  - **Cơ chế hoạt động tự động**: Khi đồng hồ thực tế nằm đúng trong thứ và khung giờ cài đặt, hệ thống tự động hiện **băng rôn Giờ vàng đang diễn ra**, gắn nhãn **`-X% Giờ vàng`**, gạch ngang giá gốc và giảm trực tiếp giá món trên cả trang Khách hàng lẫn màn hình Bán POS (ngoài khung giờ trong ngày sẽ hiện thông báo nhắc lịch Giờ vàng sắp diễn ra / đã kết thúc).
- **Mã giảm giá (`Menu → Mã giảm giá`)**:
  - Tạo *Mã ưu đãi* (tự động chuẩn hóa chữ in hoa), chọn *Kiểu giảm giá* (*Theo %* hoặc *Tiền mặt (đ)*), nhập *Mức giảm*, *Đơn tối thiểu* và chọn *Ngày hết hạn* qua biểu tượng **Lịch**.

### 4.4. Theo dõi Tổng quan kinh doanh & Báo cáo
- **Tổng quan (`Tổng quan` / `/dashboard`)**:
  - Theo dõi tức thì 4 thẻ chỉ số: **Doanh thu thuần**, **Đơn hoàn tất**, **Bàn đang dùng**, **Sản phẩm đang bán**.
  - Xem biểu đồ doanh thu theo ngày, bảng xếp hạng **Top món bán chạy** và **Hoạt động gần đây**.
  - Chọn nhanh kỳ báo cáo (*Hôm nay*, *7 ngày qua*, *30 ngày qua*, *Tháng này* hoặc *Tùy chỉnh từ ngày – đến ngày*).
- **Hệ thống báo cáo đối soát**:
  - **Nghiệp vụ POS → `Đơn bán`** & **`Lịch sử thanh toán`**: Tra cứu chi tiết từng hóa đơn và phương thức thu tiền.
  - **Hệ thống → `Tổng kết theo khoảng`** & **`Tổng kết tháng`**: Tổng hợp số đơn và doanh thu theo từng ngày / từng tháng.

### 4.5. Quản lý Nhân sự, Cấu hình quán & Sao lưu
- **Nhân viên (`Menu → Nhân viên`)**: Tạo tài khoản nhân viên mới theo 3 vai trò (**Quản trị viên**, **Quản lý cửa hàng**, **Thu ngân / POS**); hỗ trợ **Khóa / Mở khóa** tài khoản nhân viên nghỉ việc mà vẫn bảo toàn lịch sử hóa đơn.
- **Phân quyền (`Menu → Phân quyền (vai trò)`)**: Bật/tắt chi tiết từng quyền xem/thêm/sửa/xóa theo vai trò.
- **Cấu hình cửa hàng (`Menu → Cấu hình cửa hàng`)**: Thay đổi tên nhà hàng, địa chỉ, số hotline, trạng thái mở cửa và câu ghi chú chân trang hóa đơn (đồng bộ trực tiếp ra Cổng chào và trang Khách hàng).
- **Lý do xóa/trả (`Menu → Lý do xóa/trả`)**: Khi bạn xóa bất kỳ bản ghi nào (Mặt hàng, Nhóm hàng, Bàn ăn, Khu vực, Loại thuế, Gia vị, Ghi chú món ăn, Giờ vàng, Khách hàng, Mã giảm giá, Hình thức thanh toán, Thiết bị) và nhập lý do, bản ghi sẽ tự động chuyển vào đây kèm lý do xóa. Tại đây bạn có thể bấm **`Hoàn lại`** để khôi phục ngay về danh mục cũ, hoặc bấm **`Xóa luôn`** (hệ thống tự động kiểm tra và liệt kê bản ghi đang liên kết với dữ liệu nào trước khi bạn chọn **`Xóa`** hoặc **`Hủy`**).
- **Sao lưu / khôi phục (`Menu → Sao lưu / khôi phục`)**: Tạo bản sao lưu cơ sở dữ liệu `.sql` an toàn và khôi phục nhanh khi cần.

---

## 5. Hướng dẫn cài đặt & khởi chạy hệ thống

> 📂 **Lưu ý cấu trúc thư mục:** Toàn bộ mã nguồn Backend, Frontend và Docker nằm trong thư mục **`myapp/`** (`myapp/backend` và `myapp/frontend`).

### 5.1. Khởi chạy trọn bộ Web + Backend + MySQL bằng Docker (Khuyến nghị)
Đảm bảo **Docker Desktop** đang mở, sau đó chạy lệnh sau tại thư mục `myapp`:

```bash
cd myapp
docker compose up -d
```

Hệ thống sẽ khởi tạo 3 container (`restaurant_mysql` ở cổng `3308`, `restaurant_backend` ở cổng `8082`, `restaurant_frontend` ở cổng `8083`):
- 🌐 **Truy cập ứng dụng trên Trình duyệt Web**: [http://localhost:8083](http://localhost:8083)
- 🔌 **Địa chỉ API Backend**: `http://127.0.0.1:8082`
- 🔑 **Tài khoản Quản trị viên khởi tạo**: Theo cấu hình `ADMIN_EMAIL` và `ADMIN_PASSWORD` trong tệp `myapp/.env`.

> 💡 **Mẹo tải giao diện mới nhất trên trình duyệt Web:** Hệ thống đã tích hợp cơ chế tự động xóa bộ nhớ đệm Service Worker cũ. Khi vừa cập nhật bản mới, bạn chỉ cần nhấn **`Cmd + Shift + R`** (trên macOS) hoặc **`Ctrl + F5`** (trên Windows) để trình duyệt nhận ngay giao diện mới nhất giống hệt trên App.

### 5.2. Chạy ứng dụng gốc trên Máy ảo Điện thoại (iOS Simulator / Android Emulator)
Khi Backend Docker đang chạy tại cổng `8082`, mở Terminal và chuyển vào đúng thư mục `myapp/frontend`:

```bash
cd myapp/frontend
flutter pub get
flutter run --dart-define=API_BASE=http://127.0.0.1:8082
```

- **Đối với Android Emulator**: Đổi `127.0.0.1` thành `10.0.2.2` *(hỗ trợ cả `API_BASE` và `API_URL`)*:
  ```bash
  flutter run --dart-define=API_BASE=http://10.0.2.2:8082
  ```
- **Phím tắt tiện lợi khi đang chạy `flutter run`**:
  - Nhấn **`r`** (*chữ thường*): Vẽ lại nhanh thay đổi giao diện (*Hot Reload*).
  - Nhấn **`Shift + R`** (*chữ `R` hoa*): Khởi động lại trạng thái ứng dụng và tải mới toàn bộ dữ liệu từ đầu (*Hot Restart*).
  - Nếu chạy trên máy ảo iOS 120Hz (như iPhone 17 Simulator) và muốn ẩn dòng log đồng bộ khung hình nội bộ của máy ảo trên Terminal, bạn có thể chạy:
    ```bash
    flutter run --dart-define=API_BASE=http://127.0.0.1:8082 2>&1 | grep -v "platform_configuration.cc"
    ```

### 5.3. Chạy kiểm thử tự động (Automated Tests)
Bộ kiểm thử tự động kiểm tra toàn bộ nghiệp vụ và chống tràn giao diện trên 6 kích thước màn hình (`360px`, `375px`, `390px`, `430px`, `Tablet 820px`, `Desktop 1280px`):

```bash
cd myapp/frontend
flutter test test/widget_test.dart test/responsive_audit_test.dart
```

---

## 6. Câu hỏi & Xử lý tình huống thường gặp

1. **Ứng dụng báo không kết nối được máy chủ hoặc xoay tải lâu?**
   - Mở **Docker Desktop** kiểm tra xem 3 container `restaurant_mysql`, `restaurant_backend`, `restaurant_frontend` có đang ở trạng thái **Running** hay bị **Paused** không. Nếu bị tắt/tạm dừng, chạy lại `cd myapp && docker compose up -d`.
2. **Vì sao ngoài Cổng chào không thấy danh sách món ăn gợi ý?**
   - Cổng chào chỉ hiển thị **món ăn thật của quán đang còn tồn kho (`Tồn kho > 0`)**. Bạn hãy đăng nhập quyền Quản lý/Admin → vào **`Mặt hàng`** → thêm món hoặc cập nhật **`Tồn kho > 0`** → bấm **`Lưu thay đổi`**, món ăn sẽ xuất hiện ngay.
3. **Vì sao khách mở sang tab trình duyệt mới hoặc điện thoại khác thì không thấy mã đơn vừa đặt?**
   - Đây là **tính năng bảo mật riêng tư có chủ đích**: mã đơn `KH-xxxx` chỉ gắn với đúng thiết bị / tab trình duyệt đã tạo đơn để khách bàn sau hoặc người dùng máy khác không thấy đơn hàng của khách trước. Thu ngân vẫn nhìn thấy toàn bộ đơn của mọi bàn bình thường trong màn hình **Bán POS**.
4. **Vì sao khách không bấm chọn được một bàn trong danh sách?**
   - Bàn đó đang có khách ngồi (*Đang có khách*) hoặc *Đã đặt trước*. Khi khách cũ ra về, thu ngân chỉ cần bấm **`Thanh toán`** cho bàn đó trong màn hình **Bán POS** (hoặc chuyển trạng thái bàn về *Bàn trống* trong **Quản lý bàn**) là bàn sẽ mở lại cho lượt khách mới.
5. **Làm sao ngừng bán tạm thời một món đã từng có trong hóa đơn cũ?**
   - Với món đã phát sinh lịch sử doanh thu, thay vì xóa bản ghi (để tránh ảnh hưởng số liệu báo cáo cũ), bạn chỉ cần vào **`Mặt hàng`** → chỉnh **`Tồn kho = 0`** → **`Lưu thay đổi`**. Món đó sẽ lập tức ngừng nhận đơn mới từ khách hàng.
