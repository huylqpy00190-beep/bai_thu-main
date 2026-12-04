# 🍽️ Restaurant POS (`myapp`)

Tài liệu hướng dẫn sử dụng chi tiết cho **Khách hàng**, **Thu ngân / Phục vụ**, **Quản lý / Chủ quán** và hướng dẫn khởi chạy hệ thống đã được biên soạn đầy đủ tại tệp [`../README.md`](../README.md).

## Khởi chạy nhanh

```bash
# 1. Bật MySQL + Backend API + Web Frontend bằng Docker
docker compose up -d

# 2. Truy cập trên trình duyệt
# - Web App: http://localhost:8083
# - Backend API: http://127.0.0.1:8082
```

Nếu chạy trực tiếp giao diện Flutter trên máy ảo iOS Simulator:

```bash
cd frontend
flutter run --dart-define=API_URL=http://127.0.0.1:8082
```
