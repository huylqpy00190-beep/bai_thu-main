import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../core/menu.dart';
import '../widgets/common/app_ui.dart';
import '../widgets/form_dialog.dart';
import '../widgets/lookup_dropdown.dart';

class CrudPage extends StatefulWidget {
  final MenuItem m;
  const CrudPage(this.m, {super.key});

  @override
  State<CrudPage> createState() => _CrudPageState();
}

class _CrudPageState extends State<CrudPage> {
  static const Color _editBlue = Color(0xFF2563EB);
  static const int _rowsPerPage = 15;

  List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];
  Map<String, Map<int, String>> _lookupLabels = <String, Map<int, String>>{};
  bool loading = true;
  String? error;
  int _currentPage = 0;
  String _tableStatusFilter = 'ALL';
  final TextEditingController search = TextEditingController();

  bool get readOnly => widget.m.cols.every((c) => !c.editable);

  static const Map<String, Set<String>> _required = <String, Set<String>>{
    '/products': <String>{'product_name', 'category_id', 'price'},
    '/categories': <String>{'category_name', 'food_type'},
    '/tax-rates': <String>{'tax_name', 'tax_percent'},
    '/spices': <String>{'spice_name'},
    '/layout': <String>{'product_id', 'page_no', 'position'},
    '/happy-hours': <String>{
      'name',
      'start_time',
      'end_time',
      'weekdays',
      'discount_percent',
    },
    '/item-notes': <String>{'content'},
    '/areas': <String>{'area_name'},
    '/tables': <String>{'area_id', 'table_name'},
    '/payment-methods': <String>{'method_name'},
    '/void-reasons': <String>{'reason_name'},
    '/devices': <String>{'device_name'},
    '/customers': <String>{'full_name'},
    '/coupons': <String>{'code', 'discount_type', 'discount_value'},
  };

  static const Set<String> _numeric = <String>{
    'price',
    'cost_price',
    'stock_quantity',
    'low_stock_threshold',
    'extra_price',
    'tax_percent',
    'discount_percent',
    'discount_value',
    'min_order',
    'max_uses',
    'capacity',
    'page_no',
    'position',
    'category_id',
    'parent_id',
    'tax_rate_id',
    'product_id',
    'area_id',
  };

  static const Set<String> _moneyKeys = <String>{
    'price',
    'cost_price',
    'extra_price',
    'min_order',
    'total',
    'amount',
    'revenue',
  };

  static const Map<String, Set<String>> _enumValues = <String, Set<String>>{
    'food_type': <String>{'FOOD', 'DRINK', 'OTHER'},
    'discount_type': <String>{'PERCENT', 'AMOUNT'},
    'status': <String>{'AVAILABLE', 'OCCUPIED', 'RESERVED', 'DISABLED'},
  };

  static const List<MapEntry<String, String>> _foodTypeOptions =
      <MapEntry<String, String>>[
        MapEntry<String, String>('FOOD', 'Đồ ăn'),
        MapEntry<String, String>('DRINK', 'Đồ uống'),
        MapEntry<String, String>('OTHER', 'Khác'),
      ];

  static const List<MapEntry<String, String>> _discountTypeOptions =
      <MapEntry<String, String>>[
        MapEntry<String, String>('PERCENT', 'Giảm theo phần trăm (%)'),
        MapEntry<String, String>('AMOUNT', 'Giảm số tiền cố định (đ)'),
      ];

  static const List<MapEntry<String, String>> _tableStatusOptions =
      <MapEntry<String, String>>[
        MapEntry<String, String>('AVAILABLE', 'Bàn trống'),
        MapEntry<String, String>('OCCUPIED', 'Đang có khách'),
        MapEntry<String, String>('RESERVED', 'Đã đặt trước'),
        MapEntry<String, String>('DISABLED', 'Tạm ngưng'),
      ];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() => loading = true);
    }
    try {
      final dynamic response = await Api.get(widget.m.api);
      final List<dynamic> rawList = response is List<dynamic>
          ? response
          : <dynamic>[];
      rows = rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> item) => item.map(
              (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
            ),
          )
          .toList();
      await _loadReferenceNames();
      error = null;
      _currentPage = 0;
    } catch (e) {
      error = '$e';
    }
    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> _loadReferenceNames() async {
    final Map<String, Map<int, String>> nextMap = <String, Map<int, String>>{};
    for (final Col col in widget.m.cols) {
      final Map<String, String>? spec = _lookupSpec(col.key);
      if (spec == null) continue;
      try {
        final dynamic response = await Api.get(spec['api']!);
        if (response is! List<dynamic>) continue;
        final Map<int, String> idMap = <int, String>{};
        for (final dynamic item in response) {
          if (item is Map<dynamic, dynamic>) {
            final int? id = int.tryParse('${item[spec['id']] ?? item['id']}');
            final String label = '${item[spec['label']] ?? ''}'.trim();
            if (id != null && label.isNotEmpty) {
              idMap[id] = label;
            }
          }
        }
        nextMap[col.key] = idMap;
      } catch (_) {
        // Bỏ qua nếu tài khoản không có quyền đọc bảng tham chiếu phụ
      }
    }
    _lookupLabels = nextMap;
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? AppTheme.danger : AppTheme.success,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: <Widget>[
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  List<Map<String, dynamic>> get _filteredRows {
    final String q = search.text.trim().toLowerCase();
    return rows.where((Map<String, dynamic> row) {
      if (widget.m.path == '/tables' && _tableStatusFilter != 'ALL') {
        final String st = '${row['status'] ?? ''}'.trim().toUpperCase();
        if (st != _tableStatusFilter) return false;
      }
      if (q.isEmpty) return true;
      for (final Col col in widget.m.cols) {
        final String rawVal = '${row[col.key] ?? ''}'.toLowerCase();
        if (rawVal.contains(q)) return true;

        final int? lookupId = int.tryParse('${row[col.key]}');
        final Map<int, String>? refMap = _lookupLabels[col.key];
        final String? lookupName = (lookupId != null && refMap != null)
            ? refMap[lookupId]
            : null;
        if (lookupName != null && lookupName.toLowerCase().contains(q)) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  Map<String, String>? _lookupSpec(String key) {
    if (key == 'category_id' || key == 'parent_id') {
      return <String, String>{
        'api': '/categories',
        'id': 'id',
        'label': 'category_name',
      };
    }
    if (key == 'tax_rate_id') {
      return <String, String>{
        'api': '/tax-rates',
        'id': 'id',
        'label': 'tax_name',
      };
    }
    if (key == 'area_id') {
      return <String, String>{
        'api': '/areas',
        'id': 'id',
        'label': 'area_name',
      };
    }
    if (key == 'product_id') {
      return <String, String>{
        'api': '/products',
        'id': 'id',
        'label': 'product_name',
      };
    }
    return null;
  }

  String _hint(String key, [Map<String, TextEditingController>? ctrls]) {
    if (key == 'category_id') return 'Chọn nhóm hàng đã tạo trước đó';
    if (key == 'area_id') return 'Chọn khu vực phục vụ của bàn';
    if (key == 'parent_id') return 'Để trống nếu đây là nhóm hàng gốc';
    if (key == 'tax_rate_id') return 'Chọn mức thuế áp dụng (nếu có)';
    if (key == 'product_id') return 'Chọn mặt hàng cần hiển thị';
    if (key == 'method_name') return 'Ví dụ: Tiền mặt, Chuyển khoản QR, Thẻ...';
    if (key == 'start_time' || key == 'end_time') {
      return 'Nhấn biểu tượng đồng hồ hoặc nhập giờ (ví dụ 11:00)';
    }
    if (key == 'weekdays') {
      return 'Chạm vào các thứ trong tuần để bật/tắt ngày áp dụng';
    }
    if (key == 'discount_percent') return 'Từ 0 đến 100, ví dụ 15';
    if (key == 'food_type') {
      return 'Chọn phân loại nhóm hàng để đồng bộ thực đơn';
    }
    if (key == 'discount_type') {
      return 'Chọn giảm theo phần trăm (%) hoặc số tiền cố định (đ)';
    }
    if (key == 'discount_value') {
      final String type = ctrls?['discount_type']?.text.toUpperCase() ?? '';
      if (type == 'PERCENT') return 'Nhập mức giảm từ 0 đến 100 (%)';
      if (type == 'AMOUNT') return 'Nhập số tiền giảm (VNĐ), ví dụ 30000';
      return 'Nhập giá trị giảm tương ứng với loại mã giảm giá';
    }
    if (key == 'status' && widget.m.path == '/tables') {
      return 'Chọn trạng thái hiện tại của bàn';
    }
    if (key == 'start_date' || key == 'end_date') {
      return 'Nhấn biểu tượng lịch để chọn ngày nhanh';
    }
    if (key == 'email') return 'Ví dụ: khachhang@cuahang.vn';
    if (key == 'phone') return 'Nhập số điện thoại từ 8–15 chữ số';
    if (key.endsWith('_id') || key == 'parent_id') {
      return 'Nhập mã ID là số nguyên dương';
    }
    if (_numeric.contains(key)) {
      return 'Chỉ nhập số không âm, ví dụ: 45000';
    }
    if (key == 'code') {
      return 'Mã viết liền không dấu cách, tự động chuyển chữ IN HOA';
    }
    return '';
  }

  List<int>? _parseWeekdays(String input) {
    final List<int> days = <int>[];
    for (final String raw in input.split(RegExp(r'[,;]'))) {
      final String piece = raw.trim().toLowerCase();
      if (piece.isEmpty) continue;
      if (piece == 'chủ nhật' || piece == 'chu nhat' || piece == 'cn') {
        days.add(7);
        continue;
      }
      final RegExpMatch? weekday =
          RegExp(r'^thứ\s*([2-7])$').firstMatch(piece) ??
          RegExp(r'^thu\s*([2-7])$').firstMatch(piece);
      if (weekday != null) {
        days.add(int.parse(weekday.group(1)!) - 1);
        continue;
      }
      final int? number = int.tryParse(piece);
      if (number == null) return null;
      days.add(number);
    }
    final List<int> normalized = days.toSet().toList()..sort();
    return normalized.isNotEmpty &&
            normalized.every((int day) => day >= 1 && day <= 7)
        ? normalized
        : null;
  }

  Object _normalize(String key, String input) {
    String value = input.trim();
    if (key == 'discount_percent' && value.endsWith('%')) {
      value = value.substring(0, value.length - 1).trim();
    }
    if (key == 'weekdays') {
      return _parseWeekdays(value)?.join(',') ?? value;
    }
    if (key == 'start_time' || key == 'end_time') {
      final RegExpMatch? match = RegExp(
        r'^(\d{1,2})(?::(\d{1,2}))?(?::(\d{1,2}))?$',
      ).firstMatch(value);
      if (match != null) {
        final int h = int.parse(match.group(1)!);
        final int m = int.tryParse(match.group(2) ?? '0') ?? 0;
        final int s = int.tryParse(match.group(3) ?? '0') ?? 0;
        if (h <= 23 && m <= 59 && s <= 59) {
          return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
        }
      }
    }
    if (_enumValues.containsKey(key) ||
        key == 'food_type' ||
        key == 'discount_type') {
      return value.toUpperCase();
    }
    if (key == 'code') {
      return value.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    }
    return value;
  }

  int? _timeSeconds(String? value) {
    if (value == null) return null;
    final RegExpMatch? match = RegExp(
      r'^(\d{2}):(\d{2}):(\d{2})$',
    ).firstMatch(_normalize('start_time', value).toString());
    if (match == null) return null;
    return int.parse(match.group(1)!) * 3600 +
        int.parse(match.group(2)!) * 60 +
        int.parse(match.group(3)!);
  }

  String? _validate(
    String key,
    String input,
    Map<String, TextEditingController> ctrls,
  ) {
    final String value = input.trim();
    const Map<String, int> limits = <String, int>{
      'product_name': 200,
      'category_name': 150,
      'tax_name': 100,
      'spice_name': 100,
      'name': 100,
      'content': 200,
      'area_name': 100,
      'table_name': 50,
      'method_name': 100,
      'reason_name': 150,
      'device_name': 100,
      'full_name': 150,
      'code': 30,
    };
    final int? maxLength = limits[key];
    if (maxLength != null && value.length > maxLength) {
      return '${_cleanLabel(key)} tối đa $maxLength ký tự';
    }
    if (value.isEmpty) {
      final bool isRequired = _required[widget.m.path]?.contains(key) ?? false;
      return isRequired
          ? 'Vui lòng nhập ${_cleanLabel(key).toLowerCase()}'
          : null;
    }

    if (key == 'email') {
      return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
          ? null
          : 'Email chưa đúng định dạng (ví dụ: ten@cuahang.vn)';
    }
    if (key == 'phone') {
      final String digits = value.replaceAll(RegExp(r'\D'), '');
      return digits.length >= 8 &&
              digits.length <= 15 &&
              RegExp(r'^[+\d() .-]+$').hasMatch(value)
          ? null
          : 'Số điện thoại cần từ 8–15 chữ số';
    }
    if (key == 'start_time' || key == 'end_time') {
      final Object normalized = _normalize(key, value);
      if (!RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(normalized.toString())) {
        return 'Nhập giờ hợp lệ, ví dụ 11:00 hoặc 11:00:00';
      }
      final int? start = _timeSeconds(ctrls['start_time']?.text);
      final int? end = _timeSeconds(ctrls['end_time']?.text);
      if (start != null && end != null && end <= start) {
        return 'Giờ kết thúc phải sau giờ bắt đầu';
      }
      return null;
    }
    if (key == 'weekdays') {
      return _parseWeekdays(value) == null
          ? 'Nhập thứ 1–7 hoặc “Thứ 5”, nhiều ngày cách nhau dấu phẩy'
          : null;
    }
    if (key == 'discount_percent' || key == 'tax_percent') {
      final num? n = num.tryParse(_normalize(key, value).toString());
      return n == null || n < 0 || n > 100
          ? 'Nhập phần trăm từ 0 đến 100'
          : null;
    }
    if (key == 'discount_value' &&
        (ctrls['discount_type']?.text ?? '').toUpperCase() == 'PERCENT') {
      final num? percent = num.tryParse(value);
      if (percent == null || percent < 0 || percent > 100) {
        return 'Mã giảm theo phần trăm cần giá trị từ 0 đến 100';
      }
    }
    if (_numeric.contains(key)) {
      final Object normalized = _normalize(key, value);
      final num? n = num.tryParse(normalized.toString());
      if (n == null || n < 0) {
        return 'Chỉ nhập số không âm, ví dụ 125000';
      }
      if ((key.endsWith('_id') || key == 'capacity' || key == 'page_no') &&
          n < 1) {
        return 'Nhập số nguyên lớn hơn 0';
      }
      if ((key.endsWith('_id') ||
              key == 'max_uses' ||
              key == 'capacity' ||
              key == 'page_no' ||
              key == 'position') &&
          n != n.roundToDouble()) {
        return 'Nhập số nguyên dương, không có phần thập phân';
      }
      return null;
    }
    if (_enumValues.containsKey(key)) {
      return _enumValues[key]!.contains(value.toUpperCase())
          ? null
          : 'Giá trị hợp lệ: ${_enumValues[key]!.join(', ')}';
    }
    if (key == 'start_date' || key == 'end_date') {
      final RegExpMatch? match = RegExp(
        r'^(\d{4})-(\d{2})-(\d{2})$',
      ).firstMatch(value);
      if (match == null) {
        return 'Hãy chọn hoặc nhập ngày theo định dạng YYYY-MM-DD';
      }
      final DateTime? parsed = DateTime.tryParse(value);
      if (parsed == null ||
          parsed.year != int.parse(match.group(1)!) ||
          parsed.month != int.parse(match.group(2)!) ||
          parsed.day != int.parse(match.group(3)!)) {
        return 'Ngày không hợp lệ, vui lòng kiểm tra lại';
      }
      final DateTime? startDate = DateTime.tryParse(
        ctrls['start_date']?.text ?? '',
      );
      final DateTime? endDate = DateTime.tryParse(
        ctrls['end_date']?.text ?? '',
      );
      if (startDate != null && endDate != null && endDate.isBefore(startDate)) {
        return 'Ngày kết thúc phải bằng hoặc sau ngày bắt đầu';
      }
    }
    return null;
  }

  String _cleanLabel(String key) {
    if (key == 'food_type') return 'Loại nhóm hàng';
    if (key == 'discount_type') return 'Loại giảm giá';
    for (final Col column in widget.m.cols) {
      if (column.key == key) return column.label;
    }
    return key;
  }

  List<MapEntry<String, String>>? _choiceOptionsFor(String key) {
    if (key == 'food_type') return _foodTypeOptions;
    if (key == 'discount_type') return _discountTypeOptions;
    if (key == 'status' && widget.m.path == '/tables') {
      return _tableStatusOptions;
    }
    return null;
  }

  Future<void> _pickDateInto(
    BuildContext dialogContext,
    TextEditingController ctrl,
  ) async {
    final DateTime now = DateTime.now();
    final DateTime current = DateTime.tryParse(ctrl.text.trim()) ?? now;
    final DateTime? picked = await showDatePicker(
      context: dialogContext,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      ctrl.text =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _pickTimeInto(
    BuildContext dialogContext,
    TextEditingController ctrl,
  ) async {
    TimeOfDay initial = const TimeOfDay(hour: 11, minute: 0);
    final RegExpMatch? match = RegExp(
      r'^(\d{1,2}):(\d{1,2})',
    ).firstMatch(ctrl.text.trim());
    if (match != null) {
      final int? h = int.tryParse(match.group(1)!);
      final int? m = int.tryParse(match.group(2)!);
      if (h != null && m != null && h <= 23 && m <= 59) {
        initial = TimeOfDay(hour: h, minute: m);
      }
    }
    final TimeOfDay? picked = await showTimePicker(
      context: dialogContext,
      initialTime: initial,
      helpText: 'CHỌN GIỜ ÁP DỤNG',
      cancelText: 'Hủy',
      confirmText: 'Chọn giờ',
    );
    if (picked != null) {
      ctrl.text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}:00';
    }
  }

  static const List<MapEntry<int, String>> _weekdayChipItems =
      <MapEntry<int, String>>[
        MapEntry<int, String>(1, 'T2'),
        MapEntry<int, String>(2, 'T3'),
        MapEntry<int, String>(3, 'T4'),
        MapEntry<int, String>(4, 'T5'),
        MapEntry<int, String>(5, 'T6'),
        MapEntry<int, String>(6, 'T7'),
        MapEntry<int, String>(7, 'CN'),
      ];

  String _formatWeekdaysDisplay(String raw) {
    final List<int>? days = _parseWeekdays(raw);
    if (days == null || days.isEmpty) return raw;
    if (days.length == 7) return 'Cả tuần';
    if (days.length == 5 &&
        days[0] == 1 &&
        days[1] == 2 &&
        days[2] == 3 &&
        days[3] == 4 &&
        days[4] == 5) {
      return 'T2 – T6';
    }
    const Map<int, String> names = <int, String>{
      1: 'T2',
      2: 'T3',
      3: 'T4',
      4: 'T5',
      5: 'T6',
      6: 'T7',
      7: 'CN',
    };
    return days.map((int d) => names[d] ?? '$d').join(', ');
  }

  Widget _buildEditorField(
    BuildContext dialogContext,
    Col column,
    Map<String, TextEditingController> fieldControllers,
    Map<String, List<Map<String, dynamic>>> lookupData,
    VoidCallback onRefreshDialog,
  ) {
    final Map<String, String>? spec = _lookupSpec(column.key);
    if (spec != null) {
      final bool allowEmpty =
          column.key == 'parent_id' || column.key == 'tax_rate_id';
      return LookupDropdown(
        label: _cleanLabel(column.key),
        value: int.tryParse(fieldControllers[column.key]!.text),
        options: lookupData[column.key] ?? const <Map<String, dynamic>>[],
        idKey: spec['id']!,
        labelKey: spec['label']!,
        helperText: _hint(column.key, fieldControllers),
        allowNull: allowEmpty,
        nullLabel: column.key == 'parent_id'
            ? 'Không có ngành hàng cha'
            : 'Không áp dụng thuế',
        validator: (int? value) =>
            value == null &&
                (_required[widget.m.path]?.contains(column.key) ?? false)
            ? 'Vui lòng chọn ${_cleanLabel(column.key).toLowerCase()}'
            : null,
        onChanged: (int? value) {
          fieldControllers[column.key]!.text = value?.toString() ?? '';
          onRefreshDialog();
        },
      );
    }

    final List<MapEntry<String, String>>? choiceOptions = _choiceOptionsFor(
      column.key,
    );
    if (choiceOptions != null) {
      final String rawCurrent = fieldControllers[column.key]!.text
          .trim()
          .toUpperCase();
      final Set<String> validCodes = choiceOptions
          .map((MapEntry<String, String> e) => e.key)
          .toSet();
      final String? currentVal = validCodes.contains(rawCurrent)
          ? rawCurrent
          : null;

      return DropdownButtonFormField<String>(
        initialValue: currentVal,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: _cleanLabel(column.key),
          helperText: _hint(column.key, fieldControllers),
        ),
        items: <DropdownMenuItem<String>>[
          for (final MapEntry<String, String> opt in choiceOptions)
            DropdownMenuItem<String>(value: opt.key, child: Text(opt.value)),
        ],
        validator: (String? value) =>
            (value == null || value.isEmpty) &&
                (_required[widget.m.path]?.contains(column.key) ?? false)
            ? 'Vui lòng chọn ${_cleanLabel(column.key).toLowerCase()}'
            : null,
        onChanged: (String? value) {
          fieldControllers[column.key]!.text = value ?? '';
          onRefreshDialog();
        },
      );
    }

    if (column.key == 'image_url') {
      return _ProductImagePickerField(
        controller: fieldControllers[column.key]!,
        onChanged: onRefreshDialog,
      );
    }

    if (column.key == 'weekdays') {
      final TextEditingController ctrl = fieldControllers[column.key]!;
      return FormField<String>(
        initialValue: ctrl.text,
        validator: (_) => _validate(column.key, ctrl.text, fieldControllers),
        builder: (FormFieldState<String> state) {
          final Set<int> selectedDays =
              (_parseWeekdays(ctrl.text) ?? const <int>[]).toSet();
          final bool allSelected = selectedDays.length == 7;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _cleanLabel(column.key),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: () {
                      ctrl.text = allSelected ? '1,2,3,4,5' : '1,2,3,4,5,6,7';
                      state.didChange(ctrl.text);
                      onRefreshDialog();
                    },
                    child: Text(
                      allSelected ? 'Chỉ T2–T6' : 'Chọn cả tuần',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final MapEntry<int, String> d in _weekdayChipItems)
                    FilterChip(
                      label: Text(d.value),
                      selected: selectedDays.contains(d.key),
                      selectedColor: AppColors.primarySoft,
                      checkmarkColor: AppColors.primaryDark,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selectedDays.contains(d.key)
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                      ),
                      onSelected: (bool next) {
                        final Set<int> updated = Set<int>.from(selectedDays);
                        if (next) {
                          updated.add(d.key);
                        } else {
                          updated.remove(d.key);
                        }
                        final List<int> sorted = updated.toList()..sort();
                        ctrl.text = sorted.join(',');
                        state.didChange(ctrl.text);
                        onRefreshDialog();
                      },
                    ),
                ],
              ),
              if (state.errorText != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  state.errorText!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          );
        },
      );
    }

    final bool isDateField =
        column.key == 'start_date' || column.key == 'end_date';
    final bool isTimeField =
        column.key == 'start_time' || column.key == 'end_time';
    final bool isMultiline = column.key == 'description';
    final String? discountType = fieldControllers['discount_type']?.text
        .toUpperCase();
    String? suffixText;
    if (column.key == 'discount_percent' || column.key == 'tax_percent') {
      suffixText = '%';
    } else if (column.key == 'discount_value') {
      suffixText = discountType == 'PERCENT'
          ? '%'
          : (discountType == 'AMOUNT' ? 'đ' : null);
    } else if (_moneyKeys.contains(column.key)) {
      suffixText = 'đ';
    }

    final String helper = _hint(column.key, fieldControllers);

    return TextFormField(
      controller: fieldControllers[column.key],
      minLines: isMultiline ? 2 : 1,
      maxLines: isMultiline ? 3 : 1,
      keyboardType: _numeric.contains(column.key)
          ? const TextInputType.numberWithOptions(decimal: true)
          : (column.key == 'email'
                ? TextInputType.emailAddress
                : TextInputType.text),
      validator: (String? value) =>
          _validate(column.key, value ?? '', fieldControllers),
      decoration: InputDecoration(
        labelText: _cleanLabel(column.key),
        helperText: helper.isEmpty ? null : helper,
        suffixText: suffixText,
        suffixIcon: isDateField
            ? IconButton(
                tooltip: 'Chọn ngày trên lịch',
                onPressed: () async {
                  await _pickDateInto(
                    dialogContext,
                    fieldControllers[column.key]!,
                  );
                  onRefreshDialog();
                },
                icon: const Icon(Icons.calendar_month_outlined, size: 20),
              )
            : (isTimeField
                  ? IconButton(
                      tooltip: 'Chọn giờ trên đồng hồ',
                      onPressed: () async {
                        await _pickTimeInto(
                          dialogContext,
                          fieldControllers[column.key]!,
                        );
                        onRefreshDialog();
                      },
                      icon: const Icon(Icons.access_time_rounded, size: 20),
                    )
                  : null),
      ),
    );
  }

  Future<void> edit([Map<String, dynamic>? row]) async {
    final List<Col> fields = widget.m.cols
        .where((Col column) => column.editable)
        .toList();
    final Map<String, List<Map<String, dynamic>>> lookupData =
        <String, List<Map<String, dynamic>>>{};

    try {
      for (final Col column in fields) {
        final Map<String, String>? spec = _lookupSpec(column.key);
        if (spec != null) {
          final dynamic response = await Api.get(spec['api']!);
          final List<dynamic> resList = response is List<dynamic>
              ? response
              : <dynamic>[];
          lookupData[column.key] = resList
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (Map<dynamic, dynamic> e) => e.map(
                  (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
                ),
              )
              .toList();
        }
      }
    } catch (e) {
      _notify('Không tải được danh sách lựa chọn: $e', isError: true);
      return;
    }

    if (!mounted) return;

    final bool? saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CrudEditorDialog(
        title: row == null
            ? 'Thêm ${widget.m.title}'
            : 'Chỉnh sửa ${widget.m.title}',
        subtitle: row == null
            ? 'Điền đầy đủ thông tin bên dưới rồi nhấn Lưu thay đổi.'
            : 'Cập nhật thông tin cho bản ghi #${row['id']}.',
        icon: row == null ? Icons.add_box_outlined : Icons.edit_note_rounded,
        fields: fields,
        initialRow: row,
        menuPath: widget.m.path,
        lookupData: lookupData,
        fieldBuilder: _buildEditorField,
        onSubmitAsync: (Map<String, String> rawValues) async {
          final Map<String, Object?> body = <String, Object?>{};
          for (final MapEntry<String, String> entry in rawValues.entries) {
            final String value = entry.value.trim();
            if (value.isNotEmpty) {
              body[entry.key] = _normalize(entry.key, value);
            } else if (entry.key == 'parent_id' ||
                entry.key == 'tax_rate_id' ||
                entry.key == 'image_url' ||
                entry.key == 'description') {
              body[entry.key] = null;
            }
          }
          if (row == null) {
            await Api.post(widget.m.api, body);
          } else {
            await Api.put('${widget.m.api}/${row['id']}', body);
          }
        },
      ),
    );

    if (saved != true || !mounted) return;
    _notify(
      row == null
          ? 'Đã thêm mới ${widget.m.title.toLowerCase()} thành công'
          : 'Đã lưu thay đổi cho ${widget.m.title.toLowerCase()}',
    );
    await load();
  }

  Future<void> remove(Map<String, dynamic> row) async {
    const List<String> quickReasons = <String>[
      'Nhập nhầm thông tin',
      'Ngưng sử dụng / kinh doanh',
      'Dữ liệu bị trùng lặp',
    ];

    final bool? deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CrudDeleteReasonDialog(
        title: 'Xác nhận xóa ${widget.m.title.toLowerCase()}',
        subtitle:
            'Thao tác xóa bản ghi #${row['id'] ?? ''} sẽ được lưu vào nhật ký hệ thống.',
        quickReasons: quickReasons,
        onDeleteAsync: (String enteredReason) async {
          await Api.delete('${widget.m.api}/${row['id']}', <String, String>{
            'reason': enteredReason,
          });
        },
      ),
    );
    if (deleted != true || !mounted) return;
    _notify('Đã xóa bản ghi #${row['id']} thành công');
    await load();
  }

  Widget _badge(String label, Color fg, Color bg, {bool showDot = false}) {
    return AppStatusChip(
      label: label,
      color: fg,
      backgroundColor: bg,
      showDot: showDot,
    );
  }

  Widget _buildProductThumb(Object? rawUrl, {double size = 42}) {
    final resolved = Api.resolveMediaUrl(rawUrl);
    Widget fallback() => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.restaurant_rounded,
            size: size * 0.48,
            color: AppColors.primary,
          ),
        );

    if (resolved.isEmpty) return fallback();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        resolved,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      ),
    );
  }

  Widget _renderCell(Col column, Map<String, dynamic> row) {
    if (column.key == 'image_url') {
      return _buildProductThumb(row['image_url'], size: 40);
    }
    final dynamic raw = row[column.key];
    if (raw == null || '$raw'.trim().isEmpty) {
      return const Text('—', style: TextStyle(color: AppTheme.textMuted));
    }
    final String text = '$raw';

    if (column.key == 'id' || column.key == 'order_id') {
      return Text(
        '#$text',
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    if (column.key == 'order_code') {
      return Text(
        text,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w800,
        ),
      );
    }

    if (column.key == 'created_at' || column.key == 'paid_at') {
      final parsed = DateTime.tryParse(text);
      if (parsed != null) {
        return Text(formatDateTime(parsed.toLocal()));
      }
    }

    if (column.key == 'day') {
      final parsed = DateTime.tryParse(text);
      if (parsed != null) {
        return Text(
          formatDate(parsed),
          style: const TextStyle(fontWeight: FontWeight.w600),
        );
      }
    }

    if (column.key == 'food_type') {
      switch (text.toUpperCase()) {
        case 'FOOD':
          return _badge('Đồ ăn', AppTheme.primaryDark, AppTheme.primarySoft);
        case 'DRINK':
          return _badge(
            'Đồ uống',
            AppTheme.tableReserved,
            AppTheme.tableReservedBg,
          );
        default:
          return _badge('Khác', AppTheme.textSecondary, AppTheme.surfaceAlt);
      }
    }

    if (column.key == 'discount_type') {
      if (text.toUpperCase() == 'PERCENT') {
        return _badge(
          'Theo %',
          AppTheme.tableReserved,
          AppTheme.tableReservedBg,
        );
      }
      return _badge('Tiền mặt (đ)', AppTheme.success, AppTheme.successBg);
    }

    if (column.key == 'discount_value') {
      final String type = '${row['discount_type'] ?? ''}'.toUpperCase();
      return Text(
        type == 'PERCENT' ? '$text%' : formatMoney(raw),
        style: const TextStyle(fontWeight: FontWeight.w700),
      );
    }

    if (_moneyKeys.contains(column.key)) {
      return Text(
        formatMoney(raw),
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryDark,
        ),
      );
    }

    if (column.key == 'discount_percent' || column.key == 'tax_percent') {
      return Text(
        '$text%',
        style: const TextStyle(fontWeight: FontWeight.w600),
      );
    }

    if (column.key == 'stock_quantity') {
      final num? qty = num.tryParse(text);
      if (qty != null) {
        final String formatted =
            qty == qty.roundToDouble() ? qty.toInt().toString() : '$qty';
        if (qty <= 0) {
          return _badge(
            'Hết hàng ($formatted)',
            AppColors.danger,
            AppColors.dangerBg,
            showDot: true,
          );
        }
        if (qty <= 5) {
          return _badge(
            'Sắp hết ($formatted)',
            AppColors.warning,
            AppColors.warningBg,
            showDot: true,
          );
        }
        return _badge(
          'Còn $formatted',
          AppColors.success,
          AppColors.successBg,
        );
      }
    }

    if (column.key == 'status') {
      if (widget.m.path == '/tables') {
        final StatusStyle st = AppColors.tableStatusStyle(text);
        return AppStatusChip.fromStatus(st, showDot: true);
      }
      if (widget.m.path == '/payments') {
        switch (text.toUpperCase()) {
          case 'SUCCESS':
            return _badge(
              'Thành công',
              AppColors.success,
              AppColors.successBg,
              showDot: true,
            );
          case 'PENDING':
            return _badge(
              'Chờ xử lý',
              AppColors.warning,
              AppColors.warningBg,
              showDot: true,
            );
          case 'FAILED':
            return _badge(
              'Thất bại',
              AppColors.danger,
              AppColors.dangerBg,
              showDot: true,
            );
          case 'REFUNDED':
            return _badge(
              'Đã hoàn tiền',
              AppColors.textSecondary,
              AppColors.surfaceAlt,
              showDot: true,
            );
        }
      }
      final StatusStyle st = AppColors.orderStatusStyle(text);
      return AppStatusChip.fromStatus(st, showDot: true);
    }

    if (column.key == 'weekdays') {
      return Text(
        _formatWeekdaysDisplay(text),
        style: const TextStyle(fontWeight: FontWeight.w600),
      );
    }

    if (column.key == 'start_time' || column.key == 'end_time') {
      final String shortTime = text.endsWith(':00') && text.length == 8
          ? text.substring(0, 5)
          : text;
      return Text(
        shortTime,
        style: const TextStyle(fontWeight: FontWeight.w600),
      );
    }

    final int? lookupId = int.tryParse(text);
    final Map<int, String>? refMap = _lookupLabels[column.key];
    final String? lookupName = (lookupId != null && refMap != null)
        ? refMap[lookupId]
        : null;
    if (lookupName != null && lookupName.isNotEmpty) {
      return Text(
        lookupName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      );
    }

    return Text(text);
  }

  static const Set<String> _badgeKeys = <String>{
    'status',
    'food_type',
    'discount_type',
  };

  Widget _buildMobileRecordCard(Map<String, dynamic> row) {
    final List<Col> cols = widget.m.cols;
    Col? idCol;
    Col? primaryCol;
    Col? imageCol;
    final List<Col> badgeCols = <Col>[];
    final List<Col> detailCols = <Col>[];

    for (final Col col in cols) {
      if ((col.key == 'id' || col.key == 'order_id') && idCol == null) {
        idCol = col;
      } else if (col.key == 'image_url' && imageCol == null) {
        imageCol = col;
      } else if (primaryCol == null) {
        primaryCol = col;
      } else if (_badgeKeys.contains(col.key) &&
          row[col.key] != null &&
          '${row[col.key]}'.trim().isNotEmpty) {
        badgeCols.add(col);
      } else {
        detailCols.add(col);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md - 4),
      child: AppListCard(
        leading: imageCol != null
            ? _buildProductThumb(row[imageCol.key], size: 48)
            : null,
        title: primaryCol != null
            ? _renderCell(primaryCol, row)
            : Text(widget.m.title),
        trailing: idCol != null && row[idCol.key] != null
            ? AppStatusChip.count('#${row[idCol.key]}')
            : null,
        badges: <Widget>[
          for (final Col col in badgeCols) _renderCell(col, row),
        ],
        fields: <AppListCardField>[
          for (final Col col in detailCols)
            AppListCardField(
              label: _cleanLabel(col.key),
              value: _renderCell(col, row),
            ),
        ],
        onEdit: readOnly ? null : () => edit(row),
        onDelete: readOnly ? null : () => remove(row),
      ),
    );
  }

  Widget _buildEmptyState(bool hasFilter) {
    return AppEmptyState(
      icon: hasFilter ? Icons.search_off_rounded : widget.m.icon,
      title: hasFilter
          ? 'Không tìm thấy bản ghi phù hợp'
          : 'Chưa có dữ liệu ${widget.m.title.toLowerCase()}',
      subtitle: hasFilter
          ? (search.text.trim().isNotEmpty
              ? 'Không có kết quả khớp với từ khóa "${search.text.trim()}".'
              : 'Không có bản ghi nào khớp với bộ lọc đang chọn.')
          : (readOnly
              ? 'Dữ liệu báo cáo sẽ tự động xuất hiện khi có giao dịch phát sinh.'
              : 'Nhấn nút "Thêm mới" để tạo bản ghi đầu tiên cho danh mục này.'),
      actionLabel: hasFilter
          ? 'Xóa bộ lọc'
          : (!readOnly ? 'Thêm mới' : null),
      actionIcon: hasFilter
          ? Icons.filter_alt_off_rounded
          : (!readOnly ? Icons.add_rounded : null),
      secondaryAction: hasFilter,
      onAction: hasFilter
          ? () => setState(() {
                search.clear();
                _tableStatusFilter = 'ALL';
                _currentPage = 0;
              })
          : (!readOnly ? () => edit() : null),
    );
  }

  List<Widget> _buildTableFilters() {
    if (widget.m.path != '/tables') return const <Widget>[];
    return <Widget>[
      AppFilterPicker<String>(
        title: 'Lọc theo trạng thái bàn',
        prefixLabel: 'Trạng thái',
        icon: Icons.table_restaurant_outlined,
        value: _tableStatusFilter,
        options: const <AppFilterOption<String>>[
          AppFilterOption<String>(value: 'ALL', label: 'Tất cả'),
          AppFilterOption<String>(value: 'AVAILABLE', label: 'Bàn trống'),
          AppFilterOption<String>(value: 'OCCUPIED', label: 'Đang có khách'),
          AppFilterOption<String>(value: 'RESERVED', label: 'Đã đặt trước'),
          AppFilterOption<String>(value: 'DISABLED', label: 'Tạm ngưng'),
        ],
        onChanged: (String next) => setState(() {
          _tableStatusFilter = next;
          _currentPage = 0;
        }),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> visibleRows = _filteredRows;
    final bool hasSearch = search.text.trim().isNotEmpty;
    final bool hasFilter = hasSearch ||
        (widget.m.path == '/tables' && _tableStatusFilter != 'ALL');
    final bool isMobile = AppBreakpoints.isMobile(context);

    final int totalPages = visibleRows.isEmpty
        ? 1
        : ((visibleRows.length - 1) ~/ _rowsPerPage) + 1;
    final int safePage = _currentPage.clamp(0, totalPages - 1);
    final List<Map<String, dynamic>> pageRows = visibleRows
        .skip(safePage * _rowsPerPage)
        .take(_rowsPerPage)
        .toList();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool useScrollLayout = isMobile || box.maxHeight < 560;
        final double pad = AppSpacing.pagePaddingFor(box.maxWidth).left;

        final List<Widget> topChildren = <Widget>[
          AppPageHeader(
            title: widget.m.title,
            subtitle: readOnly
                ? 'Tra cứu dữ liệu tổng hợp và lịch sử giao dịch theo thời gian thực.'
                : 'Quản lý thêm mới, cập nhật và tra cứu nhanh danh sách ${widget.m.title.toLowerCase()}.',
            icon: widget.m.icon,
            hideTitleOnMobile: true,
          ),
          const SizedBox(height: AppSpacing.md),
          AppActionBar(
            searchController: search,
            searchHint: 'Tìm nhanh trong ${widget.m.title.toLowerCase()}...',
            onSearchChanged: (_) => setState(() => _currentPage = 0),
            onSearchSubmitted: (_) => load(),
            countLabel: hasFilter
                ? 'Đang hiển thị ${visibleRows.length} / ${rows.length} bản ghi'
                : 'Đang hiển thị ${visibleRows.length} bản ghi',
            onRefresh: load,
            refreshing: loading,
            onAdd: readOnly ? null : () => edit(),
            filters: _buildTableFilters(),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md - 4),
            AppErrorState(
              message: error!,
              onRetry: load,
              compact: true,
            ),
          ],
          const SizedBox(height: AppSpacing.md - 2),
        ];

        Widget buildDataTableWidget({required bool scrollVertically}) {
          final horizontalTable = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: MediaQuery.sizeOf(context).width * 0.7,
              ),
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(AppColors.surfaceAlt),
                headingRowHeight: 48,
                dataRowMinHeight: 54,
                dataRowMaxHeight: 66,
                columns: <DataColumn>[
                  for (final Col column in widget.m.cols)
                    DataColumn(
                      label: Text(
                        _cleanLabel(column.key),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  if (!readOnly)
                    const DataColumn(
                      label: Text(
                        'Thao tác',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                ],
                rows: <DataRow>[
                  for (final Map<String, dynamic> row in pageRows)
                    DataRow(
                      cells: <DataCell>[
                        for (final Col column in widget.m.cols)
                          DataCell(_renderCell(column, row)),
                        if (!readOnly)
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Tooltip(
                                  message: 'Chỉnh sửa',
                                  child: IconButton(
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          _editBlue.withValues(alpha: 0.1),
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: AppRadius.smAll,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: _editBlue,
                                      size: 19,
                                    ),
                                    onPressed: () => edit(row),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Tooltip(
                                  message: 'Xóa bản ghi',
                                  child: IconButton(
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.dangerBg,
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: AppRadius.smAll,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.danger,
                                      size: 19,
                                    ),
                                    onPressed: () => remove(row),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          );
          if (!scrollVertically) return horizontalTable;
          return SingleChildScrollView(child: horizontalTable);
        }

        Widget buildPaginationFooter() => Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(
                    'Trang ${safePage + 1} / $totalPages',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md - 4),
                  IconButton(
                    tooltip: 'Trang trước',
                    onPressed: safePage > 0
                        ? () => setState(() => _currentPage = safePage - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    tooltip: 'Trang sau',
                    onPressed: safePage < totalPages - 1
                        ? () => setState(() => _currentPage = safePage + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            );

        if (useScrollLayout) {
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                pad,
                isMobile ? AppSpacing.md : pad,
                pad,
                AppSpacing.xl,
              ),
              children: <Widget>[
                ...topChildren,
                if (loading)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xl,
                      ),
                      child: AppLoading(
                        message: 'Đang tải ${widget.m.title.toLowerCase()}...',
                      ),
                    ),
                  )
                else if (visibleRows.isEmpty)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: _buildEmptyState(hasFilter),
                  )
                else if (isMobile) ...<Widget>[
                  for (final Map<String, dynamic> row in pageRows)
                    _buildMobileRecordCard(row),
                  if (totalPages > 1)
                    Card(child: buildPaginationFooter()),
                ] else
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        buildDataTableWidget(scrollVertically: false),
                        if (totalPages > 1) ...<Widget>[
                          const Divider(height: 1),
                          buildPaginationFooter(),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...topChildren,
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: loading
                      ? AppLoading(
                          message:
                              'Đang tải ${widget.m.title.toLowerCase()}...',
                        )
                      : visibleRows.isEmpty
                          ? _buildEmptyState(hasFilter)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Expanded(
                                  child: buildDataTableWidget(
                                    scrollVertically: true,
                                  ),
                                ),
                                if (totalPages > 1) ...<Widget>[
                                  const Divider(height: 1),
                                  buildPaginationFooter(),
                                ],
                              ],
                            ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

typedef _CrudFieldBuilder = Widget Function(
  BuildContext dialogContext,
  Col column,
  Map<String, TextEditingController> fieldControllers,
  Map<String, List<Map<String, dynamic>>> lookupData,
  VoidCallback onRefreshDialog,
);

class _CrudEditorDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Col> fields;
  final Map<String, dynamic>? initialRow;
  final String menuPath;
  final Map<String, List<Map<String, dynamic>>> lookupData;
  final _CrudFieldBuilder fieldBuilder;
  final Future<void> Function(Map<String, String> values) onSubmitAsync;

  const _CrudEditorDialog({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.fields,
    required this.initialRow,
    required this.menuPath,
    required this.lookupData,
    required this.fieldBuilder,
    required this.onSubmitAsync,
  });

  @override
  State<_CrudEditorDialog> createState() => _CrudEditorDialogState();
}

class _CrudEditorDialogState extends State<_CrudEditorDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _ctrls;
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _ctrls = <String, TextEditingController>{};
    for (final Col column in widget.fields) {
      String initialText = '${widget.initialRow?[column.key] ?? ''}'.trim();
      if (widget.initialRow == null && initialText.isEmpty) {
        if (column.key == 'food_type') initialText = 'FOOD';
        if (column.key == 'discount_type') initialText = 'PERCENT';
        if (column.key == 'status' && widget.menuPath == '/tables') {
          initialText = 'AVAILABLE';
        }
        if (column.key == 'weekdays' && widget.menuPath == '/happy-hours') {
          initialText = '1,2,3,4,5,6,7';
        }
      }
      _ctrls[column.key] = TextEditingController(text: initialText);
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await widget.onSubmitAsync(<String, String>{
        for (final MapEntry<String, TextEditingController> e in _ctrls.entries)
          e.key: e.value.text,
      });
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDialogShell(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: widget.icon,
      submitLabel: 'Lưu thay đổi',
      isSubmitting: _submitting,
      errorText: _submitError,
      onCancel: () {
        FocusScope.of(context).unfocus();
        Navigator.of(context).pop(false);
      },
      onSubmit: _handleSubmit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int i = 0; i < widget.fields.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              widget.fieldBuilder(
                context,
                widget.fields[i],
                _ctrls,
                widget.lookupData,
                () => setState(() {}),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CrudDeleteReasonDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> quickReasons;
  final Future<void> Function(String reason) onDeleteAsync;

  const _CrudDeleteReasonDialog({
    required this.title,
    required this.subtitle,
    required this.quickReasons,
    required this.onDeleteAsync,
  });

  @override
  State<_CrudDeleteReasonDialog> createState() =>
      _CrudDeleteReasonDialogState();
}

class _CrudDeleteReasonDialogState extends State<_CrudDeleteReasonDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _reason = TextEditingController();
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _handleDelete() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await widget.onDeleteAsync(_reason.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDialogShell(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: Icons.delete_forever_rounded,
      isDanger: true,
      submitLabel: 'Xác nhận xóa',
      maxWidth: 460,
      isSubmitting: _submitting,
      errorText: _submitError,
      onCancel: () {
        FocusScope.of(context).unfocus();
        Navigator.of(context).pop(false);
      },
      onSubmit: _handleDelete,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Chọn nhanh hoặc nhập lý do xóa:',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String item in widget.quickReasons)
                  ActionChip(
                    label: Text(
                      item,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    onPressed: () {
                      setState(() => _reason.text = item);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _reason,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              maxLength: 255,
              decoration: const InputDecoration(
                labelText: 'Lý do xóa *',
                hintText: 'Ví dụ: Nhập nhầm thông tin mặt hàng',
              ),
              validator: (String? value) =>
                  (value == null || value.trim().length < 3)
                  ? 'Vui lòng nhập lý do từ 3 ký tự trở lên'
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductImagePickerField extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onChanged;

  const _ProductImagePickerField({
    required this.controller,
    required this.onChanged,
  });

  @override
  State<_ProductImagePickerField> createState() =>
      _ProductImagePickerFieldState();
}

class _ProductImagePickerFieldState extends State<_ProductImagePickerField> {
  static const List<MapEntry<String, String>> _sampleDishImages =
      <MapEntry<String, String>>[
    MapEntry<String, String>(
      'Táo đỏ tươi',
      'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Cam sành mọng nước',
      'https://images.unsplash.com/photo-1547514701-42782101795e?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Phở bò truyền thống',
      'https://images.unsplash.com/photo-1582878826629-29b7ad1cdc43?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Cơm phần đặc biệt',
      'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Gà rán giòn rụm',
      'https://images.unsplash.com/photo-1626645738196-c2a7c87a8f58?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Trà trái cây tươi',
      'https://images.unsplash.com/photo-1556679343-c7306c1976bc?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Cà phê sữa đá',
      'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?auto=format&fit=crop&w=600&q=80',
    ),
    MapEntry<String, String>(
      'Bánh ngọt tráng miệng',
      'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=600&q=80',
    ),
  ];

  String? _statusHint;

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      setState(
        () => _statusHint = 'Bộ nhớ tạm đang trống, hãy sao chép link ảnh trước.',
      );
      return;
    }
    widget.controller.text = text;
    setState(() => _statusHint = null);
    widget.onChanged();
  }

  Future<void> _openSampleGallery() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final pickedUrl = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.72,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Chọn nhanh hình ảnh mẫu',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(14),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 132,
                    ),
                    itemCount: _sampleDishImages.length,
                    itemBuilder: (_, idx) {
                      final entry = _sampleDishImages[idx];
                      return InkWell(
                        borderRadius: AppRadius.mdAll,
                        onTap: () => Navigator.of(sheetCtx).pop(entry.value),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.mdAll,
                            border: Border.all(color: AppColors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(
                                child: Image.network(
                                  entry.value,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const ColoredBox(
                                    color: AppColors.surfaceAlt,
                                    child: Icon(Icons.restaurant_rounded),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Text(
                                  entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (pickedUrl != null && mounted) {
      widget.controller.text = pickedUrl;
      setState(() => _statusHint = null);
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved = Api.resolveMediaUrl(widget.controller.text);

    Widget placeholder() => Container(
          height: 132,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                Icons.image_outlined,
                size: 34,
                color: AppColors.textMuted,
              ),
              SizedBox(height: 6),
              Text(
                'Chưa có hình ảnh món ăn',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Hình ảnh món ăn (hiển thị cho khách hàng)',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (resolved.isEmpty)
          placeholder()
        else
          ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: SizedBox(
              height: 140,
              width: double.infinity,
              child: Image.network(
                resolved,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => placeholder(),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
              ),
              onPressed: _openSampleGallery,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Chọn ảnh mẫu'),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
              ),
              onPressed: _pasteFromClipboard,
              icon: const Icon(Icons.content_paste_rounded, size: 18),
              label: const Text('Dán link ảnh'),
            ),
            if (widget.controller.text.trim().isNotEmpty)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  minimumSize: const Size(0, AppSpacing.minTouchTarget),
                ),
                onPressed: () {
                  widget.controller.clear();
                  setState(() => _statusHint = null);
                  widget.onChanged();
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Xóa ảnh'),
              ),
          ],
        ),
        if (_statusHint != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _statusHint!,
            style: const TextStyle(
              color: AppColors.warning,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextFormField(
          controller: widget.controller,
          onChanged: (_) {
            setState(() => _statusHint = null);
            widget.onChanged();
          },
          decoration: const InputDecoration(
            labelText: 'Đường dẫn hình ảnh (URL)',
            hintText: 'https://...',
            prefixIcon: Icon(Icons.link_rounded, size: 19),
          ),
        ),
      ],
    );
  }
}
