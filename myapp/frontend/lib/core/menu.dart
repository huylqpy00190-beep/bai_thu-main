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
      'Quản lý bàn',
      '/tables',
      '/tables',
      Icons.table_restaurant_outlined,
      [
        idCol,
        Col('area_id', 'Khu vực (ID)'),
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
      Col('product_name', 'Tên'),
      Col('category_id', 'Nhóm (ID)'),
      Col('price', 'Giá'),
      Col('cost_price', 'Giá vốn'),
      Col('stock_quantity', 'Tồn kho'),
    ]),
    MenuItem('Nhóm hàng', '/categories', '/categories', Icons.category_outlined, [
      idCol,
      Col('category_name', 'Tên'),
      Col('food_type', 'Loại (FOOD/DRINK/OTHER)'),
      Col('parent_id', 'Ngành hàng cha (ID)'),
      Col('tax_rate_id', 'Loại thuế (ID)'),
    ]),
    MenuItem('Loại thuế', '/tax-rates', '/tax-rates', Icons.percent_rounded, [
      idCol,
      Col('tax_name', 'Tên'),
      Col('tax_percent', '%'),
    ]),
    MenuItem('Gia vị', '/spices', '/spices', Icons.grain_rounded, [
      idCol,
      Col('spice_name', 'Tên'),
      Col('extra_price', 'Phụ thu'),
    ]),
    MenuItem(
      'Ghi chú món ăn',
      '/item-notes',
      '/item-notes',
      Icons.sticky_note_2_outlined,
      [
        idCol,
        Col('content', 'Nội dung'),
      ],
    ),
    MenuItem('Giờ vàng', '/happy-hours', '/happy-hours', Icons.schedule_rounded, [
      idCol,
      Col('name', 'Tên'),
      Col('start_time', 'Từ (HH:mm:ss)'),
      Col('end_time', 'Đến (HH:mm:ss)'),
      Col('weekdays', 'Thứ (1-7)'),
      Col('discount_percent', 'Giảm %'),
    ]),
    MenuItem('Khách hàng', '/customers', '/customers', Icons.people_outline_rounded, [
      idCol,
      Col('full_name', 'Tên'),
      Col('phone', 'SĐT'),
      Col('email', 'Email'),
    ]),
    MenuItem('Mã giảm giá', '/coupons', '/coupons', Icons.local_offer_outlined, [
      idCol,
      Col('code', 'Mã'),
      Col('discount_type', 'Loại (PERCENT/AMOUNT)'),
      Col('discount_value', 'Giá trị'),
      Col('min_order', 'Đơn tối thiểu'),
      Col('end_date', 'Hết hạn (YYYY-MM-DD)'),
    ]),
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
      ],
    ),
    MenuItem('Lý do xóa/trả', '/void-reasons', '/void-reasons', Icons.undo_rounded, [
      idCol,
      Col('reason_name', 'Lý do'),
    ]),
    MenuItem('Thiết bị', '/devices', '/devices', Icons.devices_other_rounded, [
      idCol,
      Col('device_name', 'Tên'),
      Col('device_type', 'Loại'),
      Col('ip_address', 'IP'),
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
