# 00_AUDIT_RULES — QUY TẮC, PHƯƠNG PHÁP LUẬN & CHUẨN MỰC KIỂM TOÁN DỰ ÁN

- **Dự án kiểm toán:** Hệ thống Quản lý Nhà hàng & Đặt bàn Fine-Dining **"L'Âme & Lửa"** ([myapp/](file:///Users/aigen/Downloads/bai_thu-main/myapp))
- **Thư mục hồ sơ kiểm toán chuẩn:** [software-audit/](file:///Users/aigen/Downloads/bai_thu-main/software-audit)
- **Tệp theo dõi tiến độ trung tâm:** [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md)
- **Chế độ thực thi:** **Read-Only Audit 100%** (Không sửa mã nguồn, không thay đổi kiến trúc, không biến đổi dữ liệu MySQL)

---

## 1. Mười Hai Quy Tắc Kiểm Toán Bất Di Bất Dịch

1. **Kiểm tra trực tiếp mã nguồn:** Đọc và phân tích trực tiếp toàn bộ tệp mã nguồn Frontend (`React/TypeScript`, `Flutter/Dart`), Backend (`Dart Shelf`), cấu hình hạ tầng (`Nginx`, `Docker`, `.gitignore`) và truy vấn SQL; tuyệt đối không suy đoán chỉ từ giao diện hiển thị.
2. **Không bỏ sót phạm vi:** Không bỏ qua bất kỳ tệp, module, trang ẩn/mồ côi, route hay chức năng nào có liên quan trong kho mã.
3. **Cấm tự ý sửa code:** Tuyệt đối không chỉnh sửa bất kỳ tệp mã nguồn nào của dự án trong suốt quá trình Audit (`git diff` trên toàn bộ tệp được theo dõi phải bằng `0`).
4. **Bảo toàn cấu trúc & kiến trúc:** Không tự ý xóa, đổi tên tệp hoặc thay đổi kiến trúc thư mục của ứng dụng.
5. **Bảo toàn nguyên trạng Database:** Không tự ý thêm, sửa, xóa dữ liệu hay thay đổi cấu trúc bảng trong MySQL `restaurant_pos` (`0` bản ghi thay đổi trước và sau mọi bài kiểm thử).
6. **Chống kết quả PASS giả:** Không đánh dấu `PASS` cho bất kỳ chức năng hay kịch bản kiểm thử nào nếu chưa thực sự kiểm tra/chạy xác minh.
7. **Bằng chứng truy xuất được 100%:** Mọi kết luận, phát hiện lỗi và con số thống kê phải đính kèm bằng chứng cụ thể: đường dẫn tệp (`file://`), số dòng lệnh, HTTP endpoint/status, câu lệnh SQL, kết quả chạy thực tế hoặc các bước tái hiện.
8. **Minh bạch mục chưa xác minh (`NOT VERIFIED`):** Nếu một tính năng đã có mã nguồn nhưng chưa thể thực thi trực tiếp do rủi ro ghi đè dữ liệu sống hoặc khác nền tảng hệ điều hành (ví dụ khôi phục đè CSDL `POST /backups/restore` hay bản chạy `.exe` Windows Native), bắt buộc ghi rõ **`NOT VERIFIED`** kèm lý do.
9. **Minh bạch mục thiếu điều kiện (`BLOCKED`):** Nếu thiếu môi trường cô lập để chạy kịch bản kiểm thử có ghi dữ liệu (ví dụ bộ test tích hợp ghi thẳng vào DB thật `restaurant_pos`), bắt buộc ghi rõ **`BLOCKED`** và nêu điều kiện còn thiếu.
10. **Phân biệt phạm vi yêu cầu với thiếu sót kỹ thuật:** Tách bạch rõ ràng *chức năng mở rộng POS tương lai chưa thuộc phạm vi hiện tại* (`OUT OF SCOPE / SCHEMA ONLY`) với *chức năng đã yêu cầu nhưng làm dở dang hoặc bị lỗi* (`PARTIAL / BROKEN`).
11. **Phân tích đến tận cùng:** Không dừng kiểm tra một module chỉ vì đã phát hiện được vài lỗi đầu tiên; phải quét hết toàn bộ bề mặt của giai đoạn đó.
12. **Liên thông và đối chiếu mâu thuẫn xuyên giai đoạn:**
    - Sau khi hoàn thành mỗi giai đoạn, cập nhật đầy đủ vào [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) (8 mục bắt buộc).
    - Trước khi bắt đầu giai đoạn tiếp theo, đọc lại `AUDIT_PROGRESS.md` và các báo cáo liên quan để kế thừa toàn bộ phát hiện trước đó.
    - **Quy tắc xử lý mâu thuẫn:** Khi phát hiện thông tin khác biệt giữa tài liệu cũ (`README.md`, `SOFTWARE_AUDIT_REPORT.md`), giả định đọc mã tĩnh ban đầu và kết quả chạy thực tế trên hệ thống sống, phải đối chiếu trực tiếp mã nguồn + bằng chứng runtime và **ghi nhận tường minh sự khác biệt** trước khi đưa ra kết luận cuối cùng.

---

## 2. Cấu Trúc Thư Mục Hồ Sơ Kiểm Toán Chuẩn (`software-audit/`)

| STT | Tệp Báo cáo Chuẩn | Giai đoạn Tương ứng | Nội dung Cốt lõi |
| :---: | :--- | :---: | :--- |
| `00` | [00_AUDIT_RULES.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/00_AUDIT_RULES.md) | Giai đoạn 0 | Quy tắc kiểm toán, chuẩn phân loại bằng chứng & quy trình kiểm soát tiến độ. |
| `01` | [01_PROJECT_DISCOVERY.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/01_PROJECT_DISCOVERY.md) | Giai đoạn 1 | Khảo sát tổng quan hệ thống, cây cấu trúc thư mục, công nghệ sử dụng & kiểm kê 17 module. |
| `02` | [02_BUSINESS_REQUIREMENTS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/02_BUSINESS_REQUIREMENTS.md) | Giai đoạn 2 | Yêu cầu nghiệp vụ nhà hàng, ma trận 53 chức năng (`F-01..F-53`), phân quyền RBAC 44 quyền & sơ đồ luồng. |
| `03` | [03_PAGE_INVENTORY.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/03_PAGE_INVENTORY.md) | Giai đoạn 3 | Kiểm kê toàn bộ 33 trang định tuyến hoạt động + 7 đơn vị Drawer/Redirect/Trang mồ côi & danh mục Component. |
| `04` | [04_ROUTE_LINK_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/04_ROUTE_LINK_AUDIT.md) | Giai đoạn 4 | Kiểm kê hệ thống route, ánh xạ 91 hạng mục liên kết nội/ngoại, kiểm toán 12 thành phần điều hướng & báo cáo link lỗi. |
| `05` | [05_FRONTEND_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/05_FRONTEND_AUDIT.md) | Giai đoạn 5 | Kiểm toán chức năng 6 lớp trên cả 2 Frontend (16 tiêu chí), ánh xạ Frontend ↔ API & kịch bản tương tác UI. |
| `06` | [06_BACKEND_API_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/06_BACKEND_API_AUDIT.md) | Giai đoạn 6 | Kiểm kê 120 API Endpoints, báo cáo chạy kiểm thử 111 kịch bản HTTP an toàn, kiểm toán kiến trúc Backend & kết nối 2 chiều. |
| `07` | [07_DATABASE_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/07_DATABASE_AUDIT.md) | Giai đoạn 7 | Kiểm toán chi tiết 40 bảng MySQL (`281` cột, `40` FK, `96` Index), sơ đồ quan hệ, truy vấn SQL/Transaction & toàn vẹn dữ liệu. |
| `08` | [08_E2E_BUSINESS_TEST.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/08_E2E_BUSINESS_TEST.md) | Giai đoạn 8 | Kiểm thử 18 luồng nghiệp vụ đầu–cuối, đối soát doanh thu 5 API (`4.445.476,00 ₫`), tải đồng thời & lỗ hổng logic nghiệp vụ. |
| `09` | [09_SECURITY_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/09_SECURITY_AUDIT.md) | Giai đoạn 9 | Kiểm toán 17 hạng mục bảo mật (`SEC-01..16`), kiểm thử xác thực (`AUTH-01..12`) & phân quyền (`RBAC`). |
| `10` | [10_UX_PERFORMANCE_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/10_UX_PERFORMANCE_AUDIT.md) | Giai đoạn 10 | Kiểm toán 18 tiêu chí UX/UI, đo đạc Responsive 5 khung nhìn (`1440px` → `360px`), hiệu năng tải/ảnh/animation & kế hoạch cải thiện UI. |
| `11` | [11_TEST_EXECUTION.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/11_TEST_EXECUTION.md) | Giai đoạn 11 | Kế hoạch kiểm thử tổng hợp 10 loại hình, 50 Test Cases trọng tâm, báo cáo chạy Build/Lint/Type/Unit/Fault/Concurrency & 16 bài Hồi quy. |
| `12` | [12_FINAL_AUDIT.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/12_FINAL_AUDIT.md) | Giai đoạn 12A | Báo cáo tổng kết 17 chỉ số định lượng, checklist 53 tính năng cuối cùng, danh mục 45 lỗi hợp nhất, đối chiếu mâu thuẫn & phán quyết Go/No-Go. |
| `13` | [13_IMPROVEMENT_ROADMAP.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/13_IMPROVEMENT_ROADMAP.md) | Giai đoạn 12B | Lộ trình khắc phục tuần tự 4 Đợt / 24 Nhiệm vụ kỹ thuật (`TASK-01..24`) đủ 9 thuộc tính bắt buộc cho từng nhiệm vụ. |
| `—` | [AUDIT_PROGRESS.md](file:///Users/aigen/Downloads/bai_thu-main/software-audit/AUDIT_PROGRESS.md) | Xuyên suốt | Nhật ký tiến độ đầy đủ 8 mục cho từng giai đoạn (GĐ 1 → GĐ 12) + Sổ đối chiếu giải quyết mâu thuẫn bằng bằng chứng. |
