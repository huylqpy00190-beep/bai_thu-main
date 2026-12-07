import 'package:flutter/material.dart';

class Col {
  final String key, label;
  final bool editable;
  const Col(this.key, this.label, {this.editable = true});
}

class MenuItem {
  final String title, path, api;
  final IconData icon;
  final List<Col> cols;
  const MenuItem(this.title, this.path, this.api, this.icon, this.cols);
}

class MenuGroup {
  final String title;
  final IconData icon;
  final List<MenuItem> items;
  const MenuGroup(this.title, this.icon, this.items);
}

const idCol = Col('id', 'ID', editable: false);

const menu = <MenuGroup>[
  MenuGroup('Nghiệp vụ POS', Icons.point_of_sale_rounded, [
    MenuItem(
      'Màn hình bán POS',
      '/layout',
      '/layout',
      Icons.grid_view_rounded,
      [],
    ),
    MenuItem(
      'Quản lý đặt bàn',
      '/reservations',
      '/reservations',
      Icons.event_seat_outlined,
      [],
    ),
    MenuItem(
      'Quản lý bàn',
      '/tables',
      '/tables',
      Icons.table_restaurant_outlined,
      [
        idCol,
        Col('area_id', 'Khu vực'),
        Col('table_name', 'Tên bàn'),
        Col('capacity', 'Số ghế'),
        Col('status', 'Trạng thái'),
      ],
    ),
    MenuItem('Khu vực', '/areas', '/areas', Icons.map_outlined, [
      idCol,
      Col('area_name', 'Tên khu vực'),
      Col('description', 'Mô tả'),
    ]),
    MenuItem('Đơn bán', '/orders', '/reports/orders', Icons.receipt_long_outlined, [
      idCol,
      Col('order_code', 'Mã đơn', editable: false),
      Col('total', 'Tổng', editable: false),
      Col('status', 'Trạng thái', editable: false),
      Col('created_at', 'Thời gian', editable: false),
    ]),
    MenuItem(
      'Lịch sử thanh toán',
      '/payments',
      '/reports/payments',
      Icons.payments_outlined,
      [
        idCol,
        Col('order_id', 'Đơn', editable: false),
        Col('method', 'Hình thức', editable: false),
        Col('amount', 'Số tiền', editable: false),
        Col('status', 'Trạng thái', editable: false),
        Col('paid_at', 'Thời gian', editable: false),
      ],
    ),
  ]),
  MenuGroup('Quản lý Danh mục', Icons.inventory_2_outlined, [
    MenuItem('Mặt hàng', '/products', '/products', Icons.fastfood_outlined, [
      idCol,
      Col('product_name', 'Tên món'),
      Col('product_code', 'Mã món'),
      Col('image_url', 'Hình ảnh'),
      Col('category_id', 'Nhóm món'),
      Col('price', 'Giá bán'),
      Col('cost_price', 'Giá vốn'),
      Col('stock_quantity', 'Tồn kho'),
      Col('low_stock_threshold', 'Ngưỡng báo hết'),
      Col('is_available', 'Mở bán'),
      Col('is_featured', 'Món nổi bật'),
      Col('dietary_tags', 'Nhãn ẩm thực'),
      Col('description', 'Mô tả'),
    ]),
    MenuItem('Nhóm hàng', '/categories', '/categories', Icons.category_outlined, [
      idCol,
      Col('category_name', 'Tên nhóm'),
      Col('food_type', 'Phân loại'),
      Col('parent_id', 'Nhóm cha'),
      Col('tax_rate_id', 'Mức thuế'),
      Col('is_active', 'Trạng thái'),
    ]),
    MenuItem('Loại thuế', '/tax-rates', '/tax-rates', Icons.percent_rounded, [
      idCol,
      Col('tax_name', 'Tên mức thuế'),
      Col('tax_percent', 'Thuế suất (%)'),
      Col('is_active', 'Trạng thái'),
    ]),
    MenuItem('Gia vị', '/spices', '/spices', Icons.grain_rounded, [
      idCol,
      Col('spice_name', 'Tên'),
      Col('extra_price', 'Phụ thu'),
      Col('is_active', 'Trạng thái'),
    ]),
    MenuItem(
      'Ghi chú món ăn',
      '/item-notes',
      '/item-notes',
      Icons.sticky_note_2_outlined,
      [
        idCol,
        Col('content', 'Nội dung ghi chú'),
        Col('apply_to', 'Áp dụng cho'),
        Col('category_id', 'Nhóm hàng riêng'),
        Col('is_active', 'Trạng thái'),
      ],
    ),
    MenuItem('Giờ vàng', '/happy-hours', '/happy-hours', Icons.schedule_rounded, [
      idCol,
      Col('name', 'Tên chương trình'),
      Col('start_time', 'Giờ bắt đầu'),
      Col('end_time', 'Giờ kết thúc'),
      Col('weekdays', 'Ngày áp dụng'),
      Col('discount_percent', 'Mức giảm (%)'),
      Col('is_active', 'Trạng thái'),
    ]),
    MenuItem('Khách hàng', '/customers', '/customers', Icons.people_outline_rounded, [
      idCol,
      Col('full_name', 'Họ tên'),
      Col('phone', 'Số điện thoại'),
      Col('email', 'Email'),
    ]),
    MenuItem('Mã giảm giá', '/coupons', '/coupons', Icons.local_offer_outlined, [
      idCol,
      Col('code', 'Mã ưu đãi'),
      Col('discount_type', 'Kiểu giảm giá'),
      Col('discount_value', 'Mức giảm'),
      Col('min_order', 'Đơn tối thiểu'),
      Col('start_date', 'Ngày bắt đầu'),
      Col('end_date', 'Ngày hết hạn'),
      Col('max_uses', 'Giới hạn lượt'),
      Col('used_count', 'Đã dùng', editable: false),
      Col('is_active', 'Trạng thái'),
    ]),
    MenuItem(
      'Ưu đãi & Sự kiện',
      '/events',
      '/events',
      Icons.celebration_outlined,
      [
        idCol,
        Col('title', 'Tiêu đề sự kiện'),
        Col('badge_label', 'Nhãn nổi bật'),
        Col('event_date_label', 'Thời gian'),
        Col('image_url', 'Hình ảnh'),
        Col('description', 'Mô tả'),
        Col('is_active', 'Hiển thị'),
      ],
    ),
    MenuItem(
      'Đánh giá khách hàng',
      '/reviews',
      '/reviews',
      Icons.reviews_outlined,
      [
        idCol,
        Col('author_name', 'Tên thực khách'),
        Col('author_title', 'Danh xưng'),
        Col('rating', 'Số sao'),
        Col('dish_name', 'Món yêu thích'),
        Col('content', 'Nội dung đánh giá'),
        Col('is_approved', 'Duyệt hiển thị'),
      ],
    ),
    MenuItem(
      'Hộp thư liên hệ',
      '/contacts',
      '/contacts',
      Icons.mark_email_unread_outlined,
      [
        idCol,
        Col('full_name', 'Họ tên', editable: false),
        Col('phone', 'Số điện thoại', editable: false),
        Col('email', 'Email', editable: false),
        Col('subject', 'Chủ đề', editable: false),
        Col('message', 'Nội dung', editable: false),
        Col('status', 'Trạng thái'),
        Col('admin_reply_note', 'Ghi chú xử lý'),
      ],
    ),
  ]),
  MenuGroup('Nhân sự & Phân quyền', Icons.badge_outlined, [
    MenuItem('Nhân viên', '/employees', '/employees', Icons.badge_outlined, []),
    MenuItem(
      'Phân quyền (vai trò)',
      '/roles',
      '/roles',
      Icons.admin_panel_settings_outlined,
      [],
    ),
  ]),
  MenuGroup('Hệ thống', Icons.settings_outlined, [
    MenuItem(
      'Tổng kết theo khoảng',
      '/range',
      '/reports/range',
      Icons.date_range_rounded,
      [
        Col('day', 'Ngày', editable: false),
        Col('orders', 'Số đơn', editable: false),
        Col('revenue', 'Doanh thu', editable: false),
      ],
    ),
    MenuItem(
      'Tổng kết tháng',
      '/monthly',
      '/reports/monthly',
      Icons.calendar_month_outlined,
      [
        Col('month', 'Tháng', editable: false),
        Col('orders', 'Số đơn', editable: false),
        Col('revenue', 'Doanh thu', editable: false),
      ],
    ),
    MenuItem(
      'Hình thức thanh toán',
      '/payment-methods',
      '/payment-methods',
      Icons.account_balance_wallet_outlined,
      [
        idCol,
        Col('method_name', 'Tên hình thức'),
        Col('is_active', 'Trạng thái'),
      ],
    ),
    MenuItem('Lý do xóa/trả', '/void-reasons', '/void-reasons', Icons.undo_rounded, [
      idCol,
      Col('reason_name', 'Lý do'),
    ]),
    MenuItem('Thiết bị', '/devices', '/devices', Icons.devices_other_rounded, [
      idCol,
      Col('device_name', 'Tên thiết bị'),
      Col('device_type', 'Loại thiết bị'),
      Col('ip_address', 'Địa chỉ IP'),
      Col('is_active', 'Trạng thái'),
    ]),
    MenuItem(
      'Cấu hình cửa hàng',
      '/store-settings',
      '/settings',
      Icons.store_outlined,
      [],
    ),
    MenuItem(
      'Sao lưu / khôi phục',
      '/backup',
      '/backups',
      Icons.backup_outlined,
      [],
    ),
  ]),
];
