# 🍽️ Hướng Dẫn Sử Dụng Hệ Thống Quản Lý & Bán Hàng Nhà Hàng (Restaurant POS)

Chào mừng bạn đến với **Restaurant POS** — ứng dụng gọi món tại bàn, thu ngân POS và quản trị nhà hàng/quán ăn hoạt động mượt mà trên **Điện thoại di động**, **Máy tính bảng (Tablet)** và **Máy tính để bàn (Web/Desktop)**.

Tài liệu này được biên soạn theo ngôn ngữ dễ hiểu, hướng dẫn từng bước cho **Khách hàng**, **Thu ngân / Phục vụ**, **Quản lý / Chủ quán** cũng như người cài đặt hệ thống.

---

## 📌 Mục lục nhanh

1. [Tổng quan 2 không gian sử dụng](#1-tổng-quan-2-không-gian-sử-dụng)
2. [Hướng dẫn dành cho Khách hàng gọi món tại bàn](#2-hướng-dẫn-dành-cho-khách-hàng-gọi-món-tại-bàn)
3. [Hướng dẫn dành cho Thu ngân & Phục vụ (Bán hàng POS)](#3-hướng-dẫn-dành-cho-thu-ngân--phục-vụ-bán-hàng-pos)
4. [Hướng dẫn dành cho Quản lý & Chủ quán](#4-hướng-dẫn-dành-cho-quản-lý--chủ-quán)
5. [Hướng dẫn khởi chạy hệ thống (Kỹ thuật)](#5-hướng-dẫn-khởi-chạy-hệ-thống-kỹ-thuật)
6. [Câu hỏi & Xử lý sự cố thường gặp](#6-câu-hỏi--xử-lý-sự-cố-thường-gặp)

---

## 1. Tổng quan 2 không gian sử dụng

Khi mở ứng dụng lần đầu, màn hình chào sẽ hiển thị **2 lựa chọn rõ ràng**:

| Không gian | Dành cho ai? | Có cần đăng nhập? | Chức năng chính |
|---|---|---|---|
| **Thực đơn & Đặt món cho Khách hàng** (`/customer`) | Thực khách ngồi tại quán | **Không cần** | Chọn bàn trống, xem ảnh món ăn, thêm món vào giỏ, gửi yêu cầu xuống quầy và xem mã đơn / tổng tiền. |
| **Đăng nhập Nhân viên / Quản lý** (`/login`) | Thu ngân, Quản lý, Chủ quán | **Có** *(do Quản trị viên cấp)* | Bán hàng tại quầy POS, gọi thêm món cho bàn đang ngồi, thanh toán hóa đơn, quản lý thực đơn, tồn kho, nhân sự và xem báo cáo doanh thu. |

> **Lưu ý bảo mật:** Trang đăng nhập nhân viên **không có nút tự đăng ký**. Chỉ Quản trị viên (`Quản trị viên toàn quyền`) mới được tạo và cấp tài khoản cho nhân viên trong mục **Nhân viên** để đảm bảo an toàn dữ liệu cửa hàng.

---

## 2. Hướng dẫn dành cho Khách hàng gọi món tại bàn

Khách hàng mở trang **Thực đơn & Đặt món** trên điện thoại hoặc máy tính bảng tại bàn và thực hiện 4 bước đơn giản:

### Bước 1: Chọn bàn đang ngồi
1. Nhấn nút **Chọn bàn** ở góc trên màn hình.
2. Danh sách bàn hiển thị rõ trạng thái từng bàn:
   - 🟢 **Bàn trống**: Có thể chạm để chọn ngay.
   - 🔴 **Đang có khách** / 🟡 **Đã đặt trước**: Đã bị khóa để tránh khách chọn nhầm bàn của người khác.

### Bước 2: Xem thực đơn, lọc món và xem hình ảnh
- **Tìm món nhanh**: Gõ tên món vào ô *Tìm món ăn, đồ uống...*.
- **Lọc theo danh mục**:
  - Trên **điện thoại**: Nhấn vào nút **Danh mục: Tất cả** để mở bảng chọn nhóm món gọn gàng.
  - Trên **máy tính**: Nhấn trực tiếp vào từng thẻ nhóm món trên thanh ngang.
- **Xem chi tiết món**: Chạm vào ảnh hoặc tên món để xem hình ảnh phóng to, mô tả nguyên liệu và giá bán.
- **Kiểm soát tồn kho tự động**:
  - Món còn ít sẽ hiện nhãn nhắc **`Còn X`**.
  - Món đã hết (`Tồn kho = 0`) sẽ hiện nhãn **`Hết hàng`** và tự động khóa nút chọn để khách không đặt nhầm.

### Bước 3: Thêm món & Ghi chú khẩu vị
1. Nhấn nút **Thêm** dưới món ăn muốn gọi, dùng nút **`-` / `+`** để chỉnh số lượng (hệ thống tự giới hạn tối đa theo số lượng tồn kho hiện có).
2. Nhấn thanh **Xem giỏ hàng** ở cuối màn hình để kiểm tra lại các món đã chọn.
3. Có thể chọn nhanh hoặc nhập ghi chú cho từng món (ví dụ: *Ít đá, Không hành, Ít cay...*) và chọn **Dùng tại bàn** hoặc **Mang đi / Đặt trước**.

### Bước 4: Gửi đơn & Theo dõi đơn ngắn gọn
- Nhấn **Gửi yêu cầu gọi món**. Hệ thống sẽ cấp một **Mã đơn ngắn gọn 4 chữ số** (ví dụ: `KH-1336` hoặc `KH-DB-2045`).
- Ngay đầu màn hình thực đơn sẽ hiển thị thẻ tóm tắt gọn gàng gồm **3 thông tin thiết yếu**:
  1. **Mã đơn** (ví dụ: `KH-1336`)
  2. **Các món đã đặt** (ví dụ: `Phở bò x2`, `Trà đào x1`)
  3. **Tổng đơn** (đã tính thuế nếu có)
- Nếu lỡ đóng khung tóm tắt trên màn hình của mình, khách chỉ cần nhấn biểu tượng **Đơn của bạn** (hóa đơn góc trên) để mở lại nhanh mã đơn vừa đặt trên chính máy đó.
- **Bảo mật riêng tư giữa các thực khách**: Mỗi thiết bị / mỗi cửa sổ trình duyệt của khách được gắn một khóa phiên riêng biệt. Nhờ đó, **mã đơn của khách nào chỉ hiển thị trên đúng máy của khách đó** — khách ngồi bàn khác hoặc mở trên máy/cửa sổ khác sẽ hoàn toàn không thấy và cũng không thể tra cứu mã đơn của người khác.

---

## 3. Hướng dẫn dành cho Thu ngân & Phục vụ (Bán hàng POS)

Sau khi đăng nhập tài khoản nhân viên, chọn **Bán POS** ở thanh điều hướng dưới cùng (trên điện thoại) hoặc menu trái (trên máy tính).

### 3.1. Giao diện tối ưu theo thiết bị
- **Trên Điện thoại**: Màn hình chia thành **3 tab chuyển nhanh** ở phía trên để thao tác thoải mái bằng một tay:
  1. **Bàn**: Xem sơ đồ bàn theo khu vực, lọc trạng thái bàn (*Tất cả / Bàn trống / Đang có khách...*). Bàn có khách tự đặt mới sẽ nổi nhãn cam **`Đơn khách mới!`**.
  2. **Chọn món**: Tìm món, lọc nhóm món và bấm **`+` / `-`** ngay trên thẻ món. Thanh tóm tắt hóa đơn luôn nổi ở đáy màn hình.
  3. **Đơn**: Tra cứu lịch sử các hóa đơn vừa bán trong ca.
- **Trên Máy tính / Tablet ngang**: Cả 3 khu vực (*Sơ đồ bàn – Lưới chọn món – Hóa đơn thanh toán*) hiển thị song song trên cùng một màn hình.

### 3.2. Gọi thêm món cho bàn đang có khách
Khi khách đang ngồi tại bàn muốn gọi thêm món:
1. Chạm vào bàn đó trên tab **Bàn** (bàn đang có trạng thái *Đang có khách*).
2. Chuyển sang **Chọn món**, chọn các món khách gọi thêm.
3. Mở **Xem hóa đơn** (trên điện thoại) hoặc nhìn cột phải (trên máy tính):
   - Phần **Đơn đang phục vụ tại bàn** liệt kê các món khách đã gọi trước đó.
   - Phần **Món gọi thêm (chưa lưu)** liệt kê các món vừa chọn thêm.
4. Nhấn nút **Lưu đơn**: Hệ thống lưu bổ sung món mới vào bàn đó mà không báo trùng bàn.

### 3.3. Thanh toán hóa đơn & Giải phóng bàn
1. Chọn bàn cần tính tiền → mở **Xem hóa đơn**.
2. Kiểm tra lại danh sách món và **Tổng thanh toán**.
3. Nhấn nút **Thanh toán** → chọn hình thức thanh toán (*Tiền mặt, Chuyển khoản QR, Thẻ...*) → xác nhận hoàn tất.
4. Sau khi thanh toán xong, tất cả đơn đang mở của bàn đó chuyển sang **Hoàn tất** và bàn tự động trở về trạng thái **Bàn trống** để đón lượt khách tiếp theo.

### 3.4. Sắp xếp nút bán nhanh
- Nhấn biểu tượng **Bố trí nút bán** (góc trên bên phải màn hình Bán POS) để ghim các món bán chạy lên đầu trang hoặc phân màu nút giúp thu ngân bấm nhanh hơn trong giờ cao điểm.

---

## 4. Hướng dẫn dành cho Quản lý & Chủ quán

Trên điện thoại, nhấn mục **Menu** (biểu tượng `☰` góc dưới bên phải) để mở đầy đủ các danh mục quản trị.

### 4.1. Thứ tự thiết lập dữ liệu lần đầu (Khuyến nghị cho quán mới)

Để khi tạo bàn hoặc tạo món ăn luôn có sẵn khu vực và nhóm món trong danh sách chọn, bạn hãy tạo theo **4 bước tuần tự** sau:

```
Bước 1: Khu vực  ──►  Quản lý bàn
Bước 2: Loại thuế (nếu có)  ──►  Nhóm hàng
Bước 3: Mặt hàng (Tên món, Hình ảnh, Nhóm món, Giá bán, Tồn kho, Mô tả)
Bước 4: Ghi chú món ăn / Gia vị / Giờ vàng / Mã giảm giá / Hình thức thanh toán
```

#### Chi tiết cách thêm Hình ảnh & Quản lý Tồn kho cho Mặt hàng (`Menu → Mặt hàng`)
1. Nhấn **Thêm mới** (hoặc nút **Chỉnh sửa** hình cây bút trên món đã có).
2. Tại mục **Hình ảnh món ăn (hiển thị cho khách hàng)**, bạn có **3 cách cực nhanh**:
   - **Chọn ảnh mẫu**: Chạm chọn ngay từ bộ sưu tập ảnh món ăn/đồ uống đẹp có sẵn.
   - **Dán link ảnh**: Sao chép địa chỉ hình ảnh từ bất kỳ trang web/fanpage nào của quán rồi bấm **Dán link ảnh** — ảnh xem trước sẽ hiện ngay lập tức.
   - **Nhập đường dẫn trực tiếp** vào ô bên dưới.
3. Nhập **Giá bán**, **Giá vốn** và **Tồn kho**:
   - Nếu nhập `Tồn kho = 0`, thực đơn của khách sẽ tự động gắn nhãn **Hết hàng** và khóa không cho đặt món đó.
   - Khi nhập thêm hàng mới, chỉ cần sửa lại số **Tồn kho > 0** rồi bấm **Lưu thay đổi**, khách sẽ đặt lại được ngay.

### 4.2. Tạo chương trình Khuyến mãi (`Giờ vàng` & `Mã giảm giá`)
- **Giờ vàng (`Menu → Giờ vàng`)**:
  - Đặt tên chương trình (ví dụ: *Ưu đãi buổi chiều*).
  - Nhấn biểu tượng **Đồng hồ** ở ô *Giờ bắt đầu* và *Giờ kết thúc* để chọn giờ nhanh.
  - Chạm trực tiếp vào các nút **`T2`, `T3`, `T4`, `T5`, `T6`, `T7`, `CN`** (hoặc bấm *Chọn cả tuần*) để chọn ngày áp dụng, không cần nhớ quy ước số.
  - Nhập **Mức giảm (%)** rồi bấm **Lưu thay đổi**.
- **Mã giảm giá (`Menu → Mã giảm giá`)**:
  - Nhập **Mã ưu đãi** (hệ thống tự viết hoa không dấu cách, ví dụ `KHAITRUONG20`).
  - Chọn **Kiểu giảm giá** (*Giảm theo phần trăm (%)* hoặc *Giảm số tiền cố định (đ)*), mức giảm, đơn tối thiểu và nhấn biểu tượng **Lịch** để chọn *Ngày hết hạn*.

### 4.3. Xem Tổng quan kinh doanh & Báo cáo doanh thu
- **Tổng quan (`Dashboard`)**: Xem nhanh 4 chỉ số quan trọng (**Doanh thu thuần**, **Đơn hoàn tất**, **Bàn đang dùng**, **Sản phẩm đang bán**), biểu đồ doanh thu theo ngày, **Top món bán chạy** và **Hoạt động gần đây**.
  - Nhấn nút **Kỳ xem** để đổi nhanh giữa *Hôm nay*, *7 ngày qua*, *30 ngày qua*, *Tháng này* hoặc *Tùy chỉnh ngày*.
- **Báo cáo chi tiết (`Menu → Hệ thống`)**:
  - **Đơn bán** & **Lịch sử thanh toán**: Tra cứu từng giao dịch.
  - **Tổng kết theo khoảng** & **Tổng kết tháng**: Đối soát doanh thu cuối ngày / cuối tháng.

### 4.4. Quản lý Nhân viên & Phân quyền
- **Nhân viên (`Menu → Nhân viên`)**:
  - Nhấn **Thêm mới** để cấp tài khoản đăng nhập cho nhân viên mới với 3 vai trò rõ ràng:
    - **Thu ngân / Bán hàng POS**: Phục vụ bán hàng, xem bàn và thanh toán.
    - **Quản lý cửa hàng**: Quản lý thực đơn, bàn, khuyến mãi và xem báo cáo.
    - **Quản trị viên toàn quyền**: Toàn quyền hệ thống, phân quyền và sao lưu dữ liệu.
  - Khi nhân viên nghỉ ca hoặc nghỉ việc, bạn có thể nhấn nút **Khóa / Mở khóa** tài khoản ngay trên thẻ nhân viên mà không làm mất lịch sử hóa đơn cũ.
- **Phân quyền vai trò (`Menu → Phân quyền`)**: Bật/tắt chi tiết từng quyền thao tác cho từng nhóm vai trò.

### 4.5. Cấu hình cửa hàng & Sao lưu dữ liệu
- **Cấu hình cửa hàng (`Menu → Cấu hình cửa hàng`)**: Cập nhật tên quán, địa chỉ, số hotline, mã số thuế và lời cảm ơn cuối hóa đơn (tự động đồng bộ sang trang gọi món của khách).
- **Sao lưu / Khôi phục (`Menu → Sao lưu / khôi phục`)**: Tạo bản sao lưu cơ sở dữ liệu định kỳ chỉ với 1 lần chạm và khôi phục lại khi cần thiết.

---

## 5. Hướng dẫn khởi chạy hệ thống (Kỹ thuật)

### 5.1. Yêu cầu môi trường
- **Docker Desktop** (để chạy cơ sở dữ liệu MySQL 8.4, Backend API và Web Server).
- **Flutter SDK 3.x** *(chỉ cần nếu bạn muốn chạy trực tiếp trên máy ảo iOS/Android hoặc chỉnh sửa giao diện)*.

### 5.2. Chạy trọn bộ bằng Docker (Nhanh nhất)
Mở Terminal tại thư mục `myapp` và chạy:

```bash
cd myapp
docker compose up -d
```

Sau khi 3 dịch vụ (`restaurant_mysql`, `restaurant_backend`, `restaurant_frontend`) chuyển sang trạng thái `Running`:
- **Ứng dụng Web (Khách hàng & Quản lý)**: Mở trình duyệt tại `http://localhost:8083`
- **Cổng API Backend**: `http://127.0.0.1:8082`
- **Tài khoản Quản trị viên mặc định**: Sử dụng thông tin `ADMIN_EMAIL` và `ADMIN_PASSWORD` được cấu hình trong tệp `myapp/.env`.

### 5.3. Chạy ứng dụng trên Máy ảo Điện thoại (iOS Simulator / Android Emulator)
Khi Backend Docker đang chạy ở cổng `8082`, mở Terminal tại `myapp/frontend`:

```bash
cd myapp/frontend
flutter pub get
flutter run --dart-define=API_URL=http://127.0.0.1:8082
```

> **Mẹo cho Android Emulator:** Nếu chạy trên máy ảo Android, thay `127.0.0.1` bằng `10.0.2.2` (`--dart-define=API_URL=http://10.0.2.2:8082`).
>
> **Cập nhật giao diện tức thì:** Trong cửa sổ Terminal đang chạy `flutter run`, nhấn phím **`R`** (chữ R hoa – Hot Restart) để áp dụng ngay lập tức mọi thay đổi giao diện mà không cần tắt mở lại ứng dụng.

---

## 6. Câu hỏi & Xử lý sự cố thường gặp

1. **Ứng dụng báo "Không kết nối được tới máy chủ" hoặc tải lâu không phản hồi?**
   - Mở **Docker Desktop** kiểm tra xem các container `restaurant_mysql` và `restaurant_backend` có đang bị tạm dừng (**Paused**) hoặc tắt hay không. Nếu bị Paused, nhấn nút **Unpause / Resume** (hoặc chạy `docker compose up -d` trong thư mục `myapp`).
2. **Vì sao khách hàng không bấm chọn được một bàn hoặc một món ăn?**
   - **Với bàn**: Bàn đó đang ở trạng thái **Đang có khách**, **Đã đặt trước** hoặc **Tạm ngưng**. Thu ngân chỉ cần thanh toán xong hóa đơn của bàn đó (hoặc đổi trạng thái bàn về *Bàn trống* trong mục *Quản lý bàn*) là khách mới có thể chọn lại.
   - **Với món ăn**: Món đó đang có **Tồn kho = 0**. Vào **Menu → Mặt hàng**, chỉnh lại số lượng **Tồn kho > 0** để mở bán lại.
3. **Khi xóa một Nhóm hàng hoặc Mặt hàng, vì sao hệ thống yêu cầu nhập lý do hoặc báo đang có dữ liệu liên quan?**
   - Hệ thống yêu cầu chọn nhanh lý do xóa để lưu nhật ký kiểm soát thất thoát cho chủ quán. Đối với món đã từng phát sinh trong hóa đơn cũ, bạn nên chỉnh **Tồn kho = 0** để ngưng bán thay vì xóa nhằm giữ nguyên lịch sử báo cáo doanh thu.
