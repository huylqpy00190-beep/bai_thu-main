import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';
import '../core/category_tree.dart';
import '../core/format.dart';
import '../core/local_image_picker.dart';
import '../core/menu.dart';
import '../core/realtime_sync.dart';
import '../widgets/common/app_ui.dart';
import '../widgets/date_range_bar.dart';
import '../widgets/form_dialog.dart';
import '../widgets/lookup_dropdown.dart';
import 'void_reasons_page.dart';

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
  bool _canWriteCurrent = true;
  String? error;
  int _currentPage = 0;
  String _tableStatusFilter = 'ALL';
  String _productStatusFilter = 'ALL';
  String _contactStatusFilter = 'ALL';
  final Set<String> _togglingCells = <String>{};
  late DateTimeRange _reportRange;
  int _reportYear = DateTime.now().year;
  final TextEditingController search = TextEditingController();
  StreamSubscription<Map<String, dynamic>>? _syncSub;

  /// Luôn lấy cấu hình cột mới nhất từ `menu` theo đường dẫn (đảm bảo Hot Reload trên máy ảo cập nhật cột ngay lập tức)
  MenuItem get _m {
    for (final MenuGroup g in menu) {
      for (final MenuItem item in g.items) {
        if (item.path == widget.m.path) return item;
      }
    }
    return widget.m;
  }

  bool get _isDateRangeReport =>
      _m.path == '/range' || _m.path == '/orders' || _m.path == '/payments';

  bool get _isMonthlyReport => _m.path == '/monthly';

  bool get readOnly =>
      _m.cols.every((c) => !c.editable) || !_canWriteCurrent;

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
    'apply_to': <String>{'ALL', 'FOOD', 'DRINK', 'OTHER'},
    'discount_type': <String>{'PERCENT', 'AMOUNT'},
    'status': <String>{'AVAILABLE', 'OCCUPIED', 'RESERVED', 'DISABLED'},
  };

  static const List<MapEntry<String, String>> _foodTypeOptions =
      <MapEntry<String, String>>[
        MapEntry<String, String>('FOOD', 'Đồ ăn'),
        MapEntry<String, String>('DRINK', 'Đồ uống'),
        MapEntry<String, String>('OTHER', 'Khác'),
      ];

  static const List<MapEntry<String, String>> _applyToOptions =
      <MapEntry<String, String>>[
        MapEntry<String, String>('ALL', 'Tất cả món ăn & đồ uống'),
        MapEntry<String, String>('FOOD', 'Chỉ Đồ ăn'),
        MapEntry<String, String>('DRINK', 'Chỉ Đồ uống'),
        MapEntry<String, String>('OTHER', 'Chỉ Món khác'),
      ];

  static const List<({String text, String applyTo})> _itemNoteQuickPresets =
      <({String text, String applyTo})>[
        (text: 'Ít đá', applyTo: 'DRINK'),
        (text: 'Không đá', applyTo: 'DRINK'),
        (text: 'Ít đường (50%)', applyTo: 'DRINK'),
        (text: 'Không đường', applyTo: 'DRINK'),
        (text: 'Ít cay', applyTo: 'FOOD'),
        (text: 'Không hành', applyTo: 'FOOD'),
        (text: 'Để riêng nước sốt', applyTo: 'FOOD'),
        (text: 'Chín kỹ', applyTo: 'FOOD'),
        (text: 'Mang lên trước', applyTo: 'ALL'),
        (text: 'Đóng gói mang về', applyTo: 'ALL'),
      ];

  static List<MapEntry<String, String>> get _discountTypeOptions =>
      <MapEntry<String, String>>[
        MapEntry<String, String>(
          'PERCENT',
          tr('Prozentualer Rabatt (%)', 'Percentage (%)', 'Giảm theo phần trăm (%)'),
        ),
        MapEntry<String, String>(
          'AMOUNT',
          tr('Fester Betrag (€)', 'Fixed Amount (€)', 'Giảm số tiền cố định (€)'),
        ),
      ];

  static const List<MapEntry<String, String>> _tableStatusOptions =
      <MapEntry<String, String>>[
        MapEntry<String, String>('AVAILABLE', 'Bàn trống'),
        MapEntry<String, String>('OCCUPIED', 'Đang có khách'),
        MapEntry<String, String>('RESERVED', 'Đã đặt trước'),
        MapEntry<String, String>('DISABLED', 'Tạm ngưng'),
      ];

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _buildFetchEndpoint() {
    if (_isDateRangeReport) {
      final from = _isoDate(_reportRange.start);
      final to = _isoDate(_reportRange.end);
      return '${_m.api}?from=$from&to=$to';
    }
    if (_isMonthlyReport) {
      return '${_m.api}?year=$_reportYear';
    }
    return _m.api;
  }

  Future<void> _syncWritePermission() async {
    final prefs = await SharedPreferences.getInstance();
    final nextWrite = AuthStore.canWriteEndpointSync(
      apiOrPath: _m.api,
      role: prefs.getString('role') ?? '',
      permissions: prefs.getStringList('permissions'),
    );
    if (mounted && _canWriteCurrent != nextWrite) {
      setState(() => _canWriteCurrent = nextWrite);
    } else {
      _canWriteCurrent = nextWrite;
    }
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _reportRange = DateTimeRange(
      start: today.subtract(const Duration(days: 29)),
      end: today,
    );
    _reportYear = today.year;
    load();
    _syncSub = RealtimeSync.instance.listen((_) {
      if (mounted && !loading) {
        load(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    search.dispose();
    _hTableScrollCtrl.dispose();
    _vTableScrollCtrl.dispose();
    super.dispose();
  }

  final ScrollController _hTableScrollCtrl = ScrollController();
  final ScrollController _vTableScrollCtrl = ScrollController();

  bool _isWideTextColumn(String key) {
    final k = key.toLowerCase();
    return k.contains('description') ||
        k.contains('content') ||
        k.contains('message') ||
        k.contains('note') ||
        k.contains('address') ||
        k.contains('reason') ||
        k.contains('summary') ||
        k.contains('title') ||
        k.contains('name');
  }

  static const List<String> _contactStatusCodes = <String>[
    'NEW',
    'READ',
    'REPLIED',
    'ARCHIVED',
  ];

  String _contactStatusLabel(String rawCode) {
    switch (rawCode.trim().toUpperCase()) {
      case 'NEW':
        return tr('Neu', 'New', 'Mới nhận');
      case 'READ':
        return tr('Gelesen', 'Read', 'Đã xem');
      case 'REPLIED':
        return tr('Beantwortet', 'Replied', 'Đã phản hồi');
      case 'ARCHIVED':
        return tr('Archiviert', 'Archived', 'Đã lưu trữ');
      default:
        return rawCode;
    }
  }

  IconData _contactStatusIcon(String rawCode) {
    switch (rawCode.trim().toUpperCase()) {
      case 'NEW':
        return Icons.mark_email_unread_rounded;
      case 'READ':
        return Icons.drafts_outlined;
      case 'REPLIED':
        return Icons.check_circle_rounded;
      case 'ARCHIVED':
      default:
        return Icons.inventory_2_outlined;
    }
  }

  ({Color fg, Color bg}) _contactStatusColors(String rawCode) {
    switch (rawCode.trim().toUpperCase()) {
      case 'NEW':
        return (fg: AppColors.warning, bg: AppColors.warningBg);
      case 'READ':
        return (fg: AppColors.tableReserved, bg: AppColors.tableReservedBg);
      case 'REPLIED':
        return (fg: AppColors.success, bg: AppColors.successBg);
      case 'ARCHIVED':
      default:
        return (fg: AppColors.textSecondary, bg: AppColors.surfaceAlt);
    }
  }

  Future<bool> _quickUpdateContactStatus(
    Map<String, dynamic> row,
    String nextCodeRaw,
  ) async {
    final Object? id = row['id'];
    final String nextCode = nextCodeRaw.trim().toUpperCase();
    if (readOnly || id == null || !_contactStatusCodes.contains(nextCode)) {
      return false;
    }
    final String lockKey = '$id:contact_status';
    if (_togglingCells.contains(lockKey)) return false;

    final String prevCode = '${row['status'] ?? 'NEW'}'.trim().toUpperCase();
    if (prevCode == nextCode) return true;

    setState(() {
      _togglingCells.add(lockKey);
      row['status'] = nextCode;
      for (final Map<String, dynamic> r in rows) {
        if ('${r['id']}' == '$id') {
          r['status'] = nextCode;
        }
      }
    });

    try {
      await Api.put('${_m.api}/$id', <String, Object?>{'status': nextCode});
      if (mounted) {
        final String label = _cleanLabel('status');
        final String stateText = _contactStatusLabel(nextCode);
        _notify(
          tr(
            '$label: $stateText',
            '$label: $stateText',
            'Đã cập nhật $label: $stateText',
          ),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          row['status'] = prevCode;
          for (final Map<String, dynamic> r in rows) {
            if ('${r['id']}' == '$id') {
              r['status'] = prevCode;
            }
          }
        });
        _notify('$e', isError: true);
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _togglingCells.remove(lockKey));
      } else {
        _togglingCells.remove(lockKey);
      }
    }
  }

  Widget _buildContactStatusSelector({
    required String currentCodeRaw,
    required ValueChanged<String>? onSelect,
    bool busy = false,
  }) {
    final String normalized = currentCodeRaw.trim().toUpperCase();
    final String activeCode = _contactStatusCodes.contains(normalized)
        ? normalized
        : 'NEW';

    Widget buildTile(String code) {
      final bool selected = activeCode == code;
      final ({Color fg, Color bg}) colors = _contactStatusColors(code);
      return Expanded(
        child: Material(
          color: selected ? colors.bg : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: (onSelect == null || busy) ? null : () => onSelect(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? colors.fg : AppColors.border,
                  width: selected ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    _contactStatusIcon(code),
                    size: 16.5,
                    color: selected ? colors.fg : AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _contactStatusLabel(code),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: selected ? colors.fg : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            buildTile('NEW'),
            const SizedBox(width: 8),
            buildTile('READ'),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            buildTile('REPLIED'),
            const SizedBox(width: 8),
            buildTile('ARCHIVED'),
          ],
        ),
      ],
    );
  }

  static const Set<String> _boolToggleKeys = <String>{
    'is_available',
    'is_featured',
    'is_active',
    'is_approved',
  };

  bool _isTruthyValue(Object? raw) {
    if (raw == null) return false;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final String s = '$raw'.trim().toLowerCase();
    return s == '1' || s == 'true' || s == 'yes';
  }

  String _boolOptionLabel(String key, bool value, {bool compact = false}) {
    switch (key) {
      case 'is_available':
        return value
            ? (compact
                  ? tr('Im Verkauf', 'On Sale', 'Đang bán')
                  : tr('Im Verkauf', 'On Sale', 'Đang mở bán'))
            : (compact
                  ? tr('Pausiert', 'Paused', 'Tạm ngưng')
                  : tr('Pausiert', 'Paused', 'Tạm ngưng bán'));
      case 'is_featured':
        return value
            ? (compact
                  ? td('Nổi bật')
                  : tr('Empfehlung', 'Featured Dish', 'Món nổi bật'))
            : (compact
                  ? tr('Standard', 'Regular', 'Thường')
                  : tr('Standardgericht', 'Regular Dish', 'Món thường'));
      case 'is_approved':
        return value
            ? tr('Freigegeben', 'Approved', 'Đã duyệt')
            : tr('Ausstehend', 'Pending', 'Chờ duyệt');
      case 'is_active':
      default:
        return value
            ? (compact
                  ? tr('Aktiv', 'Active', 'Đang dùng')
                  : tr('Aktiv', 'Active', 'Đang sử dụng'))
            : tr('Inaktiv', 'Hidden', 'Tạm ẩn');
    }
  }

  IconData _boolOptionIcon(String key, bool value) {
    if (key == 'is_featured') {
      return value ? Icons.star_rounded : Icons.star_outline_rounded;
    }
    if (key == 'is_approved') {
      return value ? Icons.verified_rounded : Icons.schedule_rounded;
    }
    if (key == 'is_available') {
      return value
          ? Icons.check_circle_rounded
          : Icons.pause_circle_outline_rounded;
    }
    return value ? Icons.check_circle_rounded : Icons.visibility_off_outlined;
  }

  Color _boolActiveFg(String key) =>
      key == 'is_featured' ? AppColors.accentGold : AppColors.success;

  Color _boolActiveBg(String key) =>
      key == 'is_featured' ? AppColors.accentGoldSoft : AppColors.successBg;

  Future<bool> _quickUpdateBoolField(
    Map<String, dynamic> row,
    String key,
    bool nextBool,
  ) async {
    final Object? id = row['id'];
    if (readOnly || id == null) return false;
    final String lockKey = '$id:$key';
    if (_togglingCells.contains(lockKey)) return false;

    final bool currentBool = _isTruthyValue(row[key]);
    if (currentBool == nextBool) return true;

    final int nextVal = nextBool ? 1 : 0;
    final Object? prevVal = row[key];

    setState(() {
      _togglingCells.add(lockKey);
      row[key] = nextVal;
      for (final Map<String, dynamic> r in rows) {
        if ('${r['id']}' == '$id') {
          r[key] = nextVal;
        }
      }
    });

    try {
      await Api.put('${_m.api}/$id', <String, Object?>{key: nextVal});
      if (mounted) {
        final String label = _cleanLabel(key);
        final String stateText = _boolOptionLabel(key, nextBool);
        _notify(
          tr(
            '$label: $stateText',
            '$label: $stateText',
            'Đã cập nhật $label: $stateText',
          ),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() {
          row[key] = prevVal;
          for (final Map<String, dynamic> r in rows) {
            if ('${r['id']}' == '$id') {
              r[key] = prevVal;
            }
          }
        });
        _notify('$e', isError: true);
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _togglingCells.remove(lockKey));
      } else {
        _togglingCells.remove(lockKey);
      }
    }
  }

  Widget _buildBoolChoiceSegment({
    required String key,
    required bool currentValue,
    required ValueChanged<bool>? onSelect,
    bool busy = false,
  }) {
    Widget buildOption(bool optionVal) {
      final bool selected = currentValue == optionVal;
      final Color activeFg = optionVal
          ? _boolActiveFg(key)
          : (key == 'is_approved' ? AppColors.warning : AppColors.textPrimary);
      final Color activeBg = optionVal
          ? _boolActiveBg(key)
          : (key == 'is_approved' ? AppColors.warningBg : AppColors.surfaceAlt);
      final Color borderCol = selected
          ? (optionVal
                ? _boolActiveFg(key)
                : (key == 'is_approved'
                      ? AppColors.warning
                      : AppColors.textSecondary))
          : AppColors.border;

      return Expanded(
        child: Material(
          color: selected ? activeBg : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: (onSelect == null || busy)
                ? null
                : () => onSelect(optionVal),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: borderCol,
                  width: selected ? 1.5 : 1.0,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    _boolOptionIcon(key, optionVal),
                    size: 16.5,
                    color: selected ? activeFg : AppColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _boolOptionLabel(key, optionVal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: selected ? activeFg : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: <Widget>[
        buildOption(true),
        const SizedBox(width: 8),
        buildOption(false),
      ],
    );
  }

  String _displayValueForDialog(Col column, Map<String, dynamic> row) {
    final raw = row[column.key];
    if (_boolToggleKeys.contains(column.key)) {
      return _boolOptionLabel(column.key, _isTruthyValue(raw));
    }
    if (_m.path == '/contacts' && column.key == 'status') {
      return _contactStatusLabel('${raw ?? 'NEW'}');
    }
    if (raw == null || '$raw'.trim().isEmpty) return '—';
    final text = '$raw';
    if (_moneyKeys.contains(column.key)) return formatMoney(raw);
    if (column.key == 'stock_quantity' ||
        column.key == 'low_stock_threshold') {
      final num? n = num.tryParse(text);
      if (n != null) {
        return n == n.roundToDouble() ? '${n.toInt()}' : '$n';
      }
    }
    if (column.key == 'created_at' || column.key == 'paid_at') {
      final parsed = DateTime.tryParse(text);
      if (parsed != null) return formatDateTime(parsed.toLocal());
    }
    final int? lookupId = int.tryParse(text);
    final Map<int, String>? refMap = _lookupLabels[column.key];
    final String? lookupName =
        (lookupId != null && refMap != null) ? refMap[lookupId] : null;
    if (lookupName != null && lookupName.isNotEmpty) return td(lookupName);
    return td(text);
  }

  Future<void> _showRecordFullDetailDialog(Map<String, dynamic> row) async {
    final Map<String, dynamic> dialogRow = Map<String, dynamic>.from(row);
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
          title: Row(
            children: <Widget>[
              Icon(_m.icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(
                    'Details ${td(_m.title)}',
                    '${td(_m.title)} Details',
                    'Chi tiết ${_m.title}',
                  ),
                  style: const TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 540),
            child: Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final Col col in _m.cols)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _cleanLabel(col.key),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 5),
                            if (col.key == 'image_url')
                              _buildProductThumb(dialogRow['image_url'], size: 88)
                            else if (_m.path == '/contacts' &&
                                col.key == 'status' &&
                                col.editable &&
                                !readOnly &&
                                dialogRow['id'] != null)
                              _buildContactStatusSelector(
                                currentCodeRaw: '${dialogRow['status'] ?? 'NEW'}',
                                busy: _togglingCells.contains(
                                  '${dialogRow['id']}:contact_status',
                                ),
                                onSelect: (String nextCode) async {
                                  setDialogState(() {
                                    dialogRow['status'] = nextCode;
                                  });
                                  await _quickUpdateContactStatus(
                                    row,
                                    nextCode,
                                  );
                                  if (ctx.mounted) {
                                    setDialogState(() {
                                      dialogRow['status'] = row['status'];
                                    });
                                  }
                                },
                              )
                            else if (_m.path == '/contacts' &&
                                col.key == 'status')
                              _renderCell(col, dialogRow)
                            else if (_boolToggleKeys.contains(col.key) &&
                                col.editable &&
                                !readOnly &&
                                dialogRow['id'] != null)
                              _buildBoolChoiceSegment(
                                key: col.key,
                                currentValue: _isTruthyValue(dialogRow[col.key]),
                                busy: _togglingCells.contains(
                                  '${dialogRow['id']}:${col.key}',
                                ),
                                onSelect: (bool nextVal) async {
                                  setDialogState(() {
                                    dialogRow[col.key] = nextVal ? 1 : 0;
                                  });
                                  await _quickUpdateBoolField(
                                    row,
                                    col.key,
                                    nextVal,
                                  );
                                  if (ctx.mounted) {
                                    setDialogState(() {
                                      dialogRow[col.key] = row[col.key];
                                    });
                                  }
                                },
                              )
                            else if (_boolToggleKeys.contains(col.key))
                              _renderCell(col, dialogRow)
                            else
                              SelectableText(
                                _displayValueForDialog(col, dialogRow),
                                style: const TextStyle(
                                  fontSize: 13.8,
                                  height: 1.45,
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            const SizedBox(height: 6),
                            const Divider(height: 1),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: <Widget>[
            if (!readOnly)
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  edit(dialogRow);
                },
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: Text(tr('Bearbeiten', 'Edit', 'Chỉnh sửa')),
              ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(td('Đóng')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> load({bool silent = false}) async {
    if (mounted && !silent) {
      setState(() => loading = true);
    }
    await _syncWritePermission();
    try {
      final dynamic response = await Api.get(_buildFetchEndpoint());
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
      if (_m.path == '/categories') {
        rows = CategoryTree.sortTreeOrder(rows);
      }
      await _loadReferenceNames();
      error = null;
      if (!silent) _currentPage = 0;
    } catch (e) {
      if (!silent) error = '$e';
    }
    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> _loadReferenceNames() async {
    final Map<String, Map<int, String>> nextMap = <String, Map<int, String>>{};
    for (final Col col in _m.cols) {
      final Map<String, String>? spec = _lookupSpec(col.key);
      if (spec == null) continue;
      try {
        final dynamic response = await Api.get(spec['api']!);
        if (response is! List<dynamic>) continue;
        final List<Map<String, dynamic>> rawMaps = response
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> item) => item.map(
                (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
              ),
            )
            .toList();
        if (col.key == 'category_id') {
          nextMap[col.key] = CategoryTree.buildBreadcrumbLabelMap(rawMaps);
        } else {
          final Map<int, String> idMap = <int, String>{};
          for (final Map<String, dynamic> item in rawMaps) {
            final int? id = int.tryParse('${item[spec['id']] ?? item['id']}');
            final String label = '${item[spec['label']] ?? ''}'.trim();
            if (id != null && label.isNotEmpty) {
              idMap[id] = label;
            }
          }
          nextMap[col.key] = idMap;
        }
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
      if (_m.path == '/tables' && _tableStatusFilter != 'ALL') {
        final String st = '${row['status'] ?? ''}'.trim().toUpperCase();
        if (st != _tableStatusFilter) return false;
      }
      if (_m.path == '/products' && _productStatusFilter != 'ALL') {
        final bool avail = _isTruthyValue(row['is_available']);
        final bool feat = _isTruthyValue(row['is_featured']);
        if (_productStatusFilter == 'AVAILABLE' && !avail) return false;
        if (_productStatusFilter == 'PAUSED' && avail) return false;
        if (_productStatusFilter == 'FEATURED' && !feat) return false;
      }
      if (_m.path == '/contacts' && _contactStatusFilter != 'ALL') {
        final String st = '${row['status'] ?? 'NEW'}'.trim().toUpperCase();
        if (st != _contactStatusFilter) return false;
      }
      if (q.isEmpty) return true;
      for (final Col col in _m.cols) {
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
    if (key == 'category_id') {
      if (_m.path == '/item-notes') {
        return 'Để trống nếu áp dụng chung; chọn nhóm nếu chỉ hiện cho riêng nhóm đó';
      }
      return 'Chọn nhóm con cụ thể (nhóm cha đã có nhóm con sẽ làm tiêu đề phân nhóm)';
    }
    if (key == 'apply_to') {
      return 'Lọc tự động để khách/thu ngân không thấy ghi chú lệch loại món';
    }
    if (key == 'content' && _m.path == '/item-notes') {
      return 'Ví dụ: Ít đá, Không hành, Để riêng sốt... (hoặc chạm mẫu nhanh bên dưới)';
    }
    if (key == 'area_id') return 'Chọn khu vực phục vụ của bàn';
    if (key == 'parent_id') {
      return 'Để trống nếu là Nhóm cha; chọn Nhóm cha nếu đây là Nhóm con';
    }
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
    if (key == 'status' && _m.path == '/tables') {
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
    if (_boolToggleKeys.contains(key)) {
      final lower = value.toLowerCase();
      return (lower == '1' || lower == 'true' || lower == 'yes') ? 1 : 0;
    }
    if (_enumValues.containsKey(key) ||
        key == 'food_type' ||
        key == 'apply_to' ||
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
      final bool isRequired = _required[_m.path]?.contains(key) ?? false;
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
      if (start != null && end != null && end == start) {
        return 'Giờ kết thúc không được trùng giờ bắt đầu';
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
    if (key == 'status' && _m.path == '/contacts') {
      final Set<String> valid = _contactStatusCodes.toSet();
      return valid.contains(value.toUpperCase())
          ? null
          : 'Giá trị hợp lệ: ${valid.join(', ')}';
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

  String _tableHeaderLabel(Col column, {required bool denseTable}) {
    final full = _cleanLabel(column.key);
    if (!denseTable) return full;
    if (column.key == 'low_stock_threshold') {
      return tr('Min.', 'Min.', 'Báo hết');
    }
    if (column.key == 'is_featured') {
      return td('Nổi bật');
    }
    return full;
  }

  String _cleanLabel(String key) {
    if (key == 'food_type') {
      return tr('Kategorieart', 'Category Type', 'Loại nhóm hàng');
    }
    if (key == 'discount_type') {
      return tr('Rabattart', 'Discount Type', 'Loại giảm giá');
    }
    for (final Col column in _m.cols) {
      if (column.key == key) return td(column.label);
    }
    return key;
  }

  List<MapEntry<String, String>>? _choiceOptionsFor(String key) {
    if (key == 'food_type') return _foodTypeOptions;
    if (key == 'apply_to') return _applyToOptions;
    if (key == 'discount_type') return _discountTypeOptions;
    if (key == 'status' && _m.path == '/tables') {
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
      final bool isOptionalItemNoteCategory =
          _m.path == '/item-notes' && column.key == 'category_id';
      final bool allowEmpty =
          column.key == 'parent_id' ||
          column.key == 'tax_rate_id' ||
          isOptionalItemNoteCategory;
      final List<Map<String, dynamic>> opts =
          lookupData[column.key] ?? const <Map<String, dynamic>>[];
      final bool lockedAsParent =
          column.key == 'parent_id' &&
          (lookupData['_locked_parent_picker']?.isNotEmpty ?? false);
      return LookupDropdown(
        label: _cleanLabel(column.key),
        value: int.tryParse(fieldControllers[column.key]!.text),
        options: opts,
        idKey: spec['id']!,
        labelKey: spec['label']!,
        enabled: !lockedAsParent,
        helperText: lockedAsParent
            ? 'Nhóm này đang là Nhóm cha (đã có nhóm con) nên giữ ở cấp cao nhất.'
            : _hint(column.key, fieldControllers),
        allowNull: allowEmpty,
        nullLabel: column.key == 'parent_id'
            ? 'Không có (Đây là Nhóm cha / Nhóm gốc)'
            : (isOptionalItemNoteCategory
                  ? 'Áp dụng cho mọi nhóm hàng phù hợp'
                  : 'Không áp dụng thuế'),
        validator: (int? value) =>
            value == null &&
                (_required[_m.path]?.contains(column.key) ?? false)
            ? 'Vui lòng chọn ${_cleanLabel(column.key).toLowerCase()} hợp lệ'
            : null,
        onChanged: (int? value) {
          fieldControllers[column.key]!.text = value?.toString() ?? '';
          onRefreshDialog();
        },
      );
    }

    if (_m.path == '/contacts' && column.key == 'status') {
      final TextEditingController ctrl = fieldControllers[column.key]!;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _cleanLabel(column.key),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.2,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          _buildContactStatusSelector(
            currentCodeRaw: ctrl.text,
            onSelect: (String nextCode) {
              ctrl.text = nextCode;
              onRefreshDialog();
            },
          ),
        ],
      );
    }

    if (_boolToggleKeys.contains(column.key)) {
      final TextEditingController ctrl = fieldControllers[column.key]!;
      final bool isTrue = _isTruthyValue(ctrl.text);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _cleanLabel(column.key),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.2,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          _buildBoolChoiceSegment(
            key: column.key,
            currentValue: isTrue,
            onSelect: (bool next) {
              ctrl.text = next ? '1' : '0';
              onRefreshDialog();
            },
          ),
        ],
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
                (_required[_m.path]?.contains(column.key) ?? false)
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
    final bool isMultiline =
        column.key == 'description' || column.key == 'admin_reply_note';
    final String? discountType = fieldControllers['discount_type']?.text
        .toUpperCase();
    String? suffixText;
    if (column.key == 'discount_percent' || column.key == 'tax_percent') {
      suffixText = '%';
    } else if (column.key == 'discount_value') {
      suffixText = discountType == 'PERCENT'
          ? '%'
          : (discountType == 'AMOUNT' ? '€' : null);
    } else if (_moneyKeys.contains(column.key)) {
      suffixText = '€';
    }

    final String helper = _hint(column.key, fieldControllers);

    final Widget textInput = TextFormField(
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
        helperMaxLines: 2,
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

    if (_m.path == '/item-notes' && column.key == 'content') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          textInput,
          const SizedBox(height: 8),
          const Text(
            'Chạm chọn nhanh mẫu ghi chú phổ biến:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final preset in _itemNoteQuickPresets)
                ActionChip(
                  visualDensity: const VisualDensity(
                    horizontal: -2,
                    vertical: -2,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  backgroundColor:
                      fieldControllers['content']!.text.trim() == preset.text
                      ? AppColors.primarySoft
                      : AppColors.surfaceAlt,
                  side: BorderSide(
                    color:
                        fieldControllers['content']!.text.trim() == preset.text
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                  label: Text(
                    preset.text,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color:
                          fieldControllers['content']!.text.trim() ==
                              preset.text
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  onPressed: () {
                    fieldControllers['content']!.text = preset.text;
                    if (fieldControllers.containsKey('apply_to')) {
                      fieldControllers['apply_to']!.text = preset.applyTo;
                    }
                    onRefreshDialog();
                  },
                ),
            ],
          ),
        ],
      );
    }

    return textInput;
  }

  Future<void> edit([Map<String, dynamic>? row]) async {
    final List<Col> fields = _m.cols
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
          final List<Map<String, dynamic>> mappedList = resList
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (Map<dynamic, dynamic> e) => e.map(
                  (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
                ),
              )
              .toList();
          if (_m.path == '/products' && column.key == 'category_id') {
            lookupData[column.key] =
                CategoryTree.buildProductCategoryOptions(mappedList);
          } else if (_m.path == '/item-notes' &&
              column.key == 'category_id') {
            final breadcrumbs = CategoryTree.buildBreadcrumbLabelMap(mappedList);
            lookupData[column.key] = CategoryTree.sortTreeOrder(mappedList)
                .map((c) {
                  final cid = CategoryTree.idOf(c);
                  final isChild = CategoryTree.parentIdOf(c) != null;
                  final bLabel =
                      (cid != null ? breadcrumbs[cid] : null) ??
                      CategoryTree.nameOf(c);
                  return <String, dynamic>{
                    ...c,
                    '_selected_label': bLabel,
                    if (isChild) '_is_child': true,
                  };
                })
                .toList();
          } else if (_m.path == '/categories' &&
              column.key == 'parent_id') {
            final int? editingId = int.tryParse('${row?['id'] ?? ''}');
            final bool isAlreadyParent =
                CategoryTree.hasChildren(mappedList, editingId);
            if (isAlreadyParent) {
              lookupData[column.key] = <Map<String, dynamic>>[];
              lookupData['_locked_parent_picker'] = <Map<String, dynamic>>[
                <String, dynamic>{'locked': true},
              ];
            } else {
              lookupData[column.key] = CategoryTree.buildValidParentOptions(
                mappedList,
                editingCategoryId: editingId,
              );
            }
          } else {
            lookupData[column.key] = mappedList;
          }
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
        title: row == null ? 'Thêm ${_m.title}' : 'Chỉnh sửa ${_m.title}',
        subtitle: row == null
            ? 'Điền đầy đủ thông tin bên dưới rồi nhấn Lưu thay đổi.'
            : 'Cập nhật thông tin cho bản ghi #${row['id']}.',
        icon: row == null ? Icons.add_box_outlined : Icons.edit_note_rounded,
        fields: fields,
        initialRow: row,
        menuPath: _m.path,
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
                entry.key == 'description' ||
                entry.key == 'admin_reply_note' ||
                (_m.path == '/item-notes' && entry.key == 'category_id')) {
              body[entry.key] = null;
            }
          }
          if (row == null) {
            await Api.post(_m.api, body);
          } else {
            await Api.put('${_m.api}/${row['id']}', body);
          }
        },
      ),
    );

    if (saved != true || !mounted) return;
    _notify(
      row == null
          ? 'Đã thêm mới ${_m.title.toLowerCase()} thành công'
          : 'Đã lưu thay đổi cho ${_m.title.toLowerCase()}',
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
        title: 'Xác nhận xóa ${_m.title.toLowerCase()}',
        subtitle:
            'Thao tác xóa bản ghi #${row['id'] ?? ''} sẽ được lưu vào nhật ký hệ thống.',
        quickReasons: quickReasons,
        onDeleteAsync: (String enteredReason) async {
          await Api.delete('${_m.api}/${row['id']}', <String, String>{
            'reason': enteredReason,
          });
        },
      ),
    );
    if (deleted != true || !mounted) return;
    _notify('Đã chuyển bản ghi #${row['id']} vào mục Lý do xóa/trả');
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
        errorBuilder: (_, _, _) => fallback(),
      ),
    );
  }

  Widget _renderCell(Col column, Map<String, dynamic> row) {
    if (column.key == 'image_url') {
      return _buildProductThumb(row['image_url'], size: 40);
    }
    final dynamic raw = row[column.key];
    if (_boolToggleKeys.contains(column.key)) {
      final bool active = _isTruthyValue(raw);
      final bool canQuickToggle =
          column.editable && !readOnly && row['id'] != null;
      final bool isFeaturedCol = column.key == 'is_featured';
      final bool isApprovedCol = column.key == 'is_approved';

      Widget chip;
      if (isFeaturedCol) {
        if (active) {
          chip = AppStatusChip(
            label: _boolOptionLabel(column.key, true, compact: true),
            icon: Icons.star_rounded,
            color: AppColors.accentGold,
            backgroundColor: AppColors.accentGoldSoft,
          );
        } else if (canQuickToggle) {
          chip = AppStatusChip(
            label: _boolOptionLabel(column.key, false, compact: true),
            icon: Icons.star_outline_rounded,
            color: AppColors.textMuted,
            backgroundColor: AppColors.surfaceAlt,
          );
        } else {
          return const Text(
            '—',
            style: TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          );
        }
      } else {
        final Color fg = active
            ? AppColors.success
            : (isApprovedCol ? AppColors.warning : AppColors.textMuted);
        final Color bg = active
            ? AppColors.successBg
            : (isApprovedCol ? AppColors.warningBg : AppColors.surfaceAlt);
        chip = _badge(
          _boolOptionLabel(column.key, active, compact: true),
          fg,
          bg,
          showDot: true,
        );
      }

      if (!canQuickToggle) return chip;

      return Tooltip(
        message: tr(
          'Klicken zum Umschalten (${_cleanLabel(column.key)})',
          'Click to toggle ${_cleanLabel(column.key)}',
          'Chạm để đổi ${_cleanLabel(column.key).toLowerCase()}',
        ),
        waitDuration: const Duration(milliseconds: 300),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => _quickUpdateBoolField(row, column.key, !active),
          child: chip,
        ),
      );
    }
    if (raw == null || '$raw'.trim().isEmpty) {
      return const Text('—', style: TextStyle(color: AppTheme.textMuted));
    }
    final String text = '$raw';

    if (_m.path == '/categories' && column.key == 'category_name') {
      final int? rowId = CategoryTree.idOf(row);
      final int childCount =
          int.tryParse('${row['child_count'] ?? ''}') ??
          (rowId == null ? 0 : CategoryTree.childrenOf(rows, rowId).length);
      final int? parentId = CategoryTree.parentIdOf(row);
      if (childCount > 0) {
        return Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.folder_outlined,
                  size: 17,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    text,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            _badge(
              'Nhóm cha ($childCount)',
              AppColors.primaryDark,
              AppColors.primarySoft,
            ),
          ],
        );
      }
      if (parentId != null) {
        return Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.subdirectory_arrow_right_rounded,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  text,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      }
    }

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

    if (column.key == 'day' ||
        column.key == 'start_date' ||
        column.key == 'end_date') {
      final RegExpMatch? isoMatch = RegExp(
        r'^(\d{4})-(\d{2})-(\d{2})',
      ).firstMatch(text.trim());
      if (isoMatch != null) {
        return Text(
          '${isoMatch.group(3)}/${isoMatch.group(2)}/${isoMatch.group(1)}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        );
      }
      final parsed = DateTime.tryParse(text);
      if (parsed != null) {
        return Text(
          formatDate(parsed),
          style: const TextStyle(fontWeight: FontWeight.w600),
        );
      }
    }

    if (column.key == 'apply_to') {
      switch (text.toUpperCase()) {
        case 'FOOD':
          return _badge('Chỉ Đồ ăn', AppTheme.primaryDark, AppTheme.primarySoft);
        case 'DRINK':
          return _badge(
            'Chỉ Đồ uống',
            const Color(0xFF0284C7),
            const Color(0xFFE0F2FE),
          );
        case 'OTHER':
          return _badge('Món khác', AppTheme.textSecondary, AppTheme.surfaceAlt);
        default:
          return _badge(
            'Tất cả món',
            AppTheme.textSecondary,
            AppTheme.surfaceAlt,
          );
      }
    }

    if (column.key == 'low_stock_threshold') {
      final num? threshold = num.tryParse(text);
      final String cleanVal = threshold == null
          ? text
          : (threshold == threshold.roundToDouble()
              ? '${threshold.toInt()}'
              : '$threshold');
      return Text(
        '≤ $cleanVal',
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      );
    }

    if (column.key == 'food_type') {
      switch (text.toUpperCase()) {
        case 'FOOD':
          return _badge(
            tr('Speisen', 'Food', 'Đồ ăn'),
            AppTheme.primaryDark,
            AppTheme.primarySoft,
          );
        case 'DRINK':
          return _badge(
            tr('Getränke', 'Drink', 'Đồ uống'),
            AppTheme.tableReserved,
            AppTheme.tableReservedBg,
          );
        default:
          return _badge(
            tr('Sonstiges', 'Other', 'Khác'),
            AppTheme.textSecondary,
            AppTheme.surfaceAlt,
          );
      }
    }

    if (column.key == 'discount_type') {
      if (text.toUpperCase() == 'PERCENT') {
        return _badge(
          '%',
          AppTheme.tableReserved,
          AppTheme.tableReservedBg,
        );
      }
      return _badge(
        tr('Betrag (€)', 'Fixed (€)', 'Tiền mặt (€)'),
        AppTheme.success,
        AppTheme.successBg,
      );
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
      final num? pct = num.tryParse(text);
      final String cleanPct = pct == null
          ? text
          : (pct == pct.roundToDouble() ? '${pct.toInt()}' : '$pct');
      return Text(
        '$cleanPct%',
        style: const TextStyle(fontWeight: FontWeight.w700),
      );
    }

    if (column.key == 'stock_quantity') {
      final num? qty = num.tryParse(text);
      if (qty != null) {
        final String formatted =
            qty == qty.roundToDouble() ? qty.toInt().toString() : '$qty';
        if (qty <= 0) {
          return _badge(
            tr('Ausverkauft ($formatted)', 'Out of stock ($formatted)', 'Hết hàng ($formatted)'),
            AppColors.danger,
            AppColors.dangerBg,
            showDot: true,
          );
        }
        if (qty <= 5) {
          return _badge(
            tr('Knapp ($formatted)', 'Low ($formatted)', 'Sắp hết ($formatted)'),
            AppColors.warning,
            AppColors.warningBg,
            showDot: true,
          );
        }
        return _badge(
          tr('Lager: $formatted', 'In stock: $formatted', 'Còn $formatted'),
          AppColors.success,
          AppColors.successBg,
        );
      }
    }

    if (column.key == 'status') {
      if (_m.path == '/contacts') {
        final String code = _contactStatusCodes.contains(text.toUpperCase())
            ? text.toUpperCase()
            : 'NEW';
        final ({Color fg, Color bg}) colors = _contactStatusColors(code);
        final Widget chip = AppStatusChip(
          label: _contactStatusLabel(code),
          icon: _contactStatusIcon(code),
          color: colors.fg,
          backgroundColor: colors.bg,
        );
        if (readOnly || !column.editable || row['id'] == null) {
          return chip;
        }
        return PopupMenuButton<String>(
          tooltip: tr(
            'Status ändern',
            'Change status',
            'Chọn trạng thái xử lý',
          ),
          initialValue: code,
          onSelected: (String nextCode) =>
              _quickUpdateContactStatus(row, nextCode),
          itemBuilder: (_) => <PopupMenuEntry<String>>[
            for (final String stCode in _contactStatusCodes)
              PopupMenuItem<String>(
                value: stCode,
                child: Row(
                  children: <Widget>[
                    Icon(
                      _contactStatusIcon(stCode),
                      size: 17,
                      color: _contactStatusColors(stCode).fg,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _contactStatusLabel(stCode),
                        style: TextStyle(
                          fontWeight: stCode == code
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: stCode == code
                              ? _contactStatusColors(stCode).fg
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (stCode == code)
                      Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: _contactStatusColors(stCode).fg,
                      ),
                  ],
                ),
              ),
          ],
          child: chip,
        );
      }
      if (_m.path == '/tables') {
        final StatusStyle st = AppColors.tableStatusStyle(text);
        return AppStatusChip.fromStatus(st, showDot: true);
      }
      if (_m.path == '/payments') {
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

    final bool denseTable = _m.cols.length >= 10;
    final int? lookupId = int.tryParse(text);
    final Map<int, String>? refMap = _lookupLabels[column.key];
    final String? lookupName = (lookupId != null && refMap != null)
        ? refMap[lookupId]
        : null;
    if (lookupName != null && lookupName.isNotEmpty) {
      final String displayLookup = td(lookupName);
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: denseTable ? 128 : 195),
        child: Tooltip(
          message: displayLookup,
          waitDuration: const Duration(milliseconds: 350),
          child: Text(
            displayLookup,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, height: 1.28),
          ),
        ),
      );
    }

    final String displayText = td(text);
    final int colCount = _m.cols.length;
    final bool isDescCol = column.key == 'description' ||
        column.key == 'content' ||
        column.key == 'message';
    final int longThreshold = denseTable
        ? 58
        : (colCount <= 3 && isDescCol ? 150 : (colCount <= 6 ? 96 : 72));
    final bool isLong = displayText.length > longThreshold;
    final double cellMaxW = denseTable
        ? (isDescCol ? 185 : (_isWideTextColumn(column.key) ? 164 : 114))
        : (colCount <= 3
            ? (isDescCol || _isWideTextColumn(column.key) ? 560 : 260)
            : (colCount <= 6
                ? (isDescCol || _isWideTextColumn(column.key) ? 400 : 230)
                : (_isWideTextColumn(column.key) ? 270 : 190)));
    final Widget textWidget = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: cellMaxW),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            displayText,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(height: 1.32),
          ),
          if (isLong)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                tr('Vollständig ↗', 'View full ↗', 'Xem đầy đủ ↗'),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
        ],
      ),
    );

    if (!isLong) {
      return displayText.length > 28
          ? Tooltip(
              message: displayText,
              waitDuration: const Duration(milliseconds: 350),
              child: textWidget,
            )
          : textWidget;
    }

    return Tooltip(
      message: text,
      waitDuration: const Duration(milliseconds: 350),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: () => _showRecordFullDetailDialog(row),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: textWidget,
        ),
      ),
    );
  }

  static const Set<String> _badgeKeys = <String>{
    'status',
    'food_type',
    'apply_to',
    'is_active',
    'is_available',
    'is_featured',
    'is_approved',
    'discount_type',
  };

  Widget _buildMobileRecordCard(Map<String, dynamic> row) {
    final List<Col> cols = _m.cols;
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
            : Text(_m.title),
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
        onTap: _m.path == '/orders'
            ? () => _showOrderDetailsDialog(row)
            : () => _showRecordFullDetailDialog(row),
      ),
    );
  }

  Future<void> _showOrderDetailsDialog(Map<String, dynamic> row) async {
    final codeOrId = '${row['order_code'] ?? row['id'] ?? ''}'.trim();
    if (codeOrId.isEmpty) return;
    try {
      final detail = await Api.getOrderDetail(codeOrId);
      if (!mounted) return;
      final items = (detail['items'] as List?) ?? const <dynamic>[];
      final double sub =
          double.tryParse('${detail['subtotal'] ?? 0}') ?? 0.0;
      final double tax =
          double.tryParse('${detail['tax_amount'] ?? 0}') ?? 0.0;
      final double disc =
          double.tryParse('${detail['discount_amount'] ?? 0}') ?? 0.0;
      final double total =
          double.tryParse('${detail['total_amount'] ?? row['total'] ?? 0}') ??
              0.0;
      final String statusLabel =
          AppColors.orderStatusStyle('${detail['status'] ?? ''}').label;
      final String rawTable =
          '${detail['table_name'] ?? detail['table_id'] ?? '—'}';

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            tr(
              'Bestelldetails ${detail['order_code'] ?? '#$codeOrId'}',
              'Order Details ${detail['order_code'] ?? '#$codeOrId'}',
              'Chi tiết đơn ${detail['order_code'] ?? '#$codeOrId'}',
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 480),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    '${tr('Tisch', 'Table', 'Bàn')}: ${td(rawTable)}  •  ${tr('Status', 'Status', 'Trạng thái')}: $statusLabel',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if ('${detail['note'] ?? ''}'.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      '${tr('Notiz', 'Note', 'Ghi chú')}: ${detail['note']}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  if (items.isEmpty)
                    Text(
                      tr(
                        'Keine Bestellpositionen vorhanden.',
                        'No item details found.',
                        'Không có chi tiết món ăn.',
                      ),
                    )
                  else
                    for (final dynamic it in items)
                      if (it is Map)
                        Builder(
                          builder: (_) {
                            final num? qNum =
                                num.tryParse('${it['quantity'] ?? 1}');
                            final String cleanQty = qNum == null
                                ? '${it['quantity'] ?? 1}'
                                : (qNum == qNum.roundToDouble()
                                    ? '${qNum.toInt()}'
                                    : '$qNum');
                            final double unitP =
                                double.tryParse('${it['unit_price'] ?? 0}') ??
                                    0.0;
                            final double qtyD = (qNum ?? 1).toDouble();
                            final double lineSub = unitP > 0
                                ? double.parse(
                                    (unitP * qtyD).toStringAsFixed(2),
                                  )
                                : (double.tryParse(
                                      '${it['total_price'] ?? 0}',
                                    ) ??
                                    0.0);

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${td(it['product_name'] ?? 'Món')} × $cleanQty',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        if ('${it['note'] ?? ''}'
                                            .trim()
                                            .isNotEmpty)
                                          Text(
                                            '${tr('Notiz', 'Note', 'Ghi chú')}: ${td(it['note'])}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    formatMoney(lineSub),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  if (tax > 0 || disc > 0) ...<Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          tr('Zwischensumme:', 'Subtotal:', 'Tạm tính:'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          formatMoney(sub),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (tax > 0) ...<Widget>[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            tr('MwSt. (VAT):', 'VAT:', 'Thuế VAT:'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            formatMoney(tax),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (disc > 0) ...<Widget>[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            tr('Rabatt:', 'Discount:', 'Giảm giá:'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '-${formatMoney(disc)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        tr('Gesamtsumme:', 'Total Paid:', 'Tổng thanh toán:'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        formatMoney(total),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(td('Đóng')),
            ),
          ],
        ),
      );
    } catch (e) {
      _notify('$e', isError: true);
    }
  }

  Widget _buildEmptyState(bool hasFilter) {
    return AppEmptyState(
      icon: hasFilter ? Icons.search_off_rounded : _m.icon,
      title: hasFilter
          ? 'Không tìm thấy bản ghi phù hợp'
          : 'Chưa có dữ liệu ${_m.title.toLowerCase()}',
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
                _productStatusFilter = 'ALL';
                _contactStatusFilter = 'ALL';
                _currentPage = 0;
              })
          : ((!readOnly && _m.path != '/contacts') ? () => edit() : null),
    );
  }

  List<Widget> _buildTableFilters() {
    if (_m.path == '/contacts') {
      return <Widget>[
        AppFilterPicker<String>(
          title: tr('Nach Status filtern', 'Filter by status', 'Lọc theo trạng thái xử lý'),
          prefixLabel: tr('Status', 'Status', 'Trạng thái'),
          icon: Icons.mark_email_read_outlined,
          value: _contactStatusFilter,
          options: <AppFilterOption<String>>[
            AppFilterOption<String>(
              value: 'ALL',
              label: tr('Alle Anfragen', 'All Messages', 'Tất cả'),
            ),
            for (final String stCode in _contactStatusCodes)
              AppFilterOption<String>(
                value: stCode,
                label: _contactStatusLabel(stCode),
              ),
          ],
          onChanged: (String next) => setState(() {
            _contactStatusFilter = next;
            _currentPage = 0;
          }),
        ),
      ];
    }
    if (_m.path == '/products') {
      return <Widget>[
        AppFilterPicker<String>(
          title: tr('Nach Status filtern', 'Filter products', 'Lọc trạng thái mặt hàng'),
          prefixLabel: tr('Filter', 'Filter', 'Hiển thị'),
          icon: Icons.tune_rounded,
          value: _productStatusFilter,
          options: <AppFilterOption<String>>[
            AppFilterOption<String>(
              value: 'ALL',
              label: tr('Alle Gerichte', 'All Items', 'Tất cả'),
            ),
            AppFilterOption<String>(
              value: 'AVAILABLE',
              label: tr('Im Verkauf', 'On Sale', 'Đang mở bán'),
            ),
            AppFilterOption<String>(
              value: 'PAUSED',
              label: tr('Pausiert', 'Paused', 'Tạm ngưng bán'),
            ),
            AppFilterOption<String>(
              value: 'FEATURED',
              label: tr('Empfehlung', 'Featured', 'Món nổi bật'),
            ),
          ],
          onChanged: (String next) => setState(() {
            _productStatusFilter = next;
            _currentPage = 0;
          }),
        ),
      ];
    }
    if (_m.path == '/tables') {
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
    if (_isDateRangeReport) {
      return <Widget>[
        DateRangeBar(
          range: _reportRange,
          onChanged: (DateTimeRange next) {
            setState(() {
              _reportRange = next;
              _currentPage = 0;
            });
            load();
          },
        ),
      ];
    }
    if (_isMonthlyReport) {
      final int currentY = DateTime.now().year;
      return <Widget>[
        AppFilterPicker<int>(
          title: 'Chọn năm xem báo cáo',
          prefixLabel: 'Năm',
          icon: Icons.calendar_today_outlined,
          value: _reportYear,
          options: <AppFilterOption<int>>[
            for (int y = currentY; y >= currentY - 4; y--)
              AppFilterOption<int>(value: y, label: 'Năm $y'),
          ],
          onChanged: (int nextYear) {
            setState(() {
              _reportYear = nextYear;
              _currentPage = 0;
            });
            load();
          },
        ),
      ];
    }
    return const <Widget>[];
  }

  @override
  Widget build(BuildContext context) {
    if (_m.path == '/void-reasons') {
      return const VoidReasonsPage();
    }
    final List<Map<String, dynamic>> visibleRows = _filteredRows;
    final bool hasSearch = search.text.trim().isNotEmpty;
    final bool hasFilter =
        hasSearch ||
        (_m.path == '/tables' && _tableStatusFilter != 'ALL') ||
        (_m.path == '/products' && _productStatusFilter != 'ALL') ||
        (_m.path == '/contacts' && _contactStatusFilter != 'ALL');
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
            title: td(_m.title),
            subtitle: readOnly
                ? tr(
                    'Echtzeit-Berichtsdaten und Transaktionsverlauf.',
                    'Real-time summary reports and transaction history.',
                    'Tra cứu dữ liệu tổng hợp và lịch sử giao dịch theo thời gian thực.',
                  )
                : tr(
                    'Einträge in ${td(_m.title)} anlegen, bearbeiten und durchsuchen.',
                    'Create, update, and search records in ${td(_m.title)}.',
                    'Quản lý thêm mới, cập nhật và tra cứu nhanh danh sách ${_m.title.toLowerCase()}.',
                  ),
            icon: _m.icon,
            hideTitleOnMobile: true,
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          AppActionBar(
            searchController: search,
            searchHint: tr(
              'Schnellsuche in ${td(_m.title)}...',
              'Search in ${td(_m.title)}...',
              'Tìm nhanh trong ${_m.title.toLowerCase()}...',
            ),
            onSearchChanged: (_) => setState(() => _currentPage = 0),
            onSearchSubmitted: (_) => load(),
            countLabel: hasFilter
                ? tr(
                    '${visibleRows.length} / ${rows.length} Einträge',
                    'Showing ${visibleRows.length} / ${rows.length} records',
                    'Đang hiển thị ${visibleRows.length} / ${rows.length} bản ghi',
                  )
                : tr(
                    '${visibleRows.length} Einträge',
                    'Showing ${visibleRows.length} records',
                    'Đang hiển thị ${visibleRows.length} bản ghi',
                  ),
            onRefresh: load,
            refreshing: loading,
            onAdd: (readOnly || _m.path == '/contacts') ? null : () => edit(),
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
          final bool denseTable = _m.cols.length >= 10;
          final int colCount = _m.cols.length;
          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints tableBox) {
              final double fallbackW =
                  (box.maxWidth - pad * 2 - 4).clamp(0.0, 4000.0);
              final double rawW = tableBox.maxWidth.isFinite
                  ? tableBox.maxWidth
                  : fallbackW;
              final double minTableW =
                  (rawW - (scrollVertically ? 12 : 0)).clamp(0.0, 4000.0);

              final Widget dataTable = ConstrainedBox(
                constraints: BoxConstraints(minWidth: minTableW),
                child: DataTable(
                  columnSpacing:
                      denseTable ? 12 : (colCount <= 3 ? 32 : 20),
                  horizontalMargin: denseTable ? 12 : 20,
                  headingRowColor:
                      WidgetStateProperty.all(AppColors.surfaceAlt),
                  headingRowHeight: 46,
                  dataRowMinHeight: 54,
                  dataRowMaxHeight: 92,
                  columns: <DataColumn>[
                    for (final Col column in _m.cols)
                      DataColumn(
                        tooltip: _cleanLabel(column.key),
                        label: Text(
                          _tableHeaderLabel(column, denseTable: denseTable),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    if (!readOnly || _m.path == '/orders')
                      DataColumn(
                        label: Text(
                          td('Thao tác'),
                          style: const TextStyle(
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
                          for (final Col column in _m.cols)
                            DataCell(_renderCell(column, row)),
                          if (_m.path == '/orders')
                            DataCell(
                              Tooltip(
                                message: tr(
                                  'Bestelldetails anzeigen',
                                  'View order details',
                                  'Xem chi tiết đơn hàng',
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    color: _editBlue,
                                    size: 19,
                                  ),
                                  onPressed: () =>
                                      _showOrderDetailsDialog(row),
                                ),
                              ),
                            )
                          else if (!readOnly)
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Tooltip(
                                    message: tr(
                                      'Vollständige Details',
                                      'View full details',
                                      'Xem đầy đủ nội dung',
                                    ),
                                    child: IconButton(
                                      constraints:
                                          const BoxConstraints.tightFor(
                                        width: 32,
                                        height: 32,
                                      ),
                                      padding: EdgeInsets.zero,
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.surfaceAlt,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: AppRadius.smAll,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        color: AppColors.textSecondary,
                                        size: 17,
                                      ),
                                      onPressed: () =>
                                          _showRecordFullDetailDialog(row),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Tooltip(
                                    message: td('Sửa'),
                                    child: IconButton(
                                      constraints:
                                          const BoxConstraints.tightFor(
                                        width: 32,
                                        height: 32,
                                      ),
                                      padding: EdgeInsets.zero,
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
                                        size: 17.5,
                                      ),
                                      onPressed: () => edit(row),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Tooltip(
                                    message: td('Xóa'),
                                    child: IconButton(
                                      constraints:
                                          const BoxConstraints.tightFor(
                                        width: 32,
                                        height: 32,
                                      ),
                                      padding: EdgeInsets.zero,
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.dangerBg,
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: AppRadius.smAll,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.danger,
                                        size: 17.5,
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
              );

              if (!scrollVertically) {
                return Scrollbar(
                  controller: _hTableScrollCtrl,
                  thumbVisibility: true,
                  scrollbarOrientation: ScrollbarOrientation.bottom,
                  notificationPredicate: (ScrollNotification n) =>
                      n.metrics.axis == Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: _hTableScrollCtrl,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 10),
                    child: dataTable,
                  ),
                );
              }

              return Scrollbar(
                controller: _vTableScrollCtrl,
                thumbVisibility: true,
                notificationPredicate: (ScrollNotification n) =>
                    n.metrics.axis == Axis.vertical,
                child: Scrollbar(
                  controller: _hTableScrollCtrl,
                  thumbVisibility: true,
                  scrollbarOrientation: ScrollbarOrientation.bottom,
                  notificationPredicate: (ScrollNotification n) =>
                      n.metrics.axis == Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: _hTableScrollCtrl,
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      controller: _vTableScrollCtrl,
                      padding: const EdgeInsets.only(right: 12, bottom: 12),
                      child: dataTable,
                    ),
                  ),
                ),
              );
            },
          );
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
                    tr(
                      'Seite ${safePage + 1} / $totalPages',
                      'Page ${safePage + 1} / $totalPages',
                      'Trang ${safePage + 1} / $totalPages',
                    ),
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
                        message: 'Đang tải ${_m.title.toLowerCase()}...',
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
          padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...topChildren,
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: loading
                      ? AppLoading(
                          message: 'Đang tải ${_m.title.toLowerCase()}...',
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
      if ((column.key == 'start_date' || column.key == 'end_date') &&
          initialText.contains('T')) {
        initialText = initialText.split('T').first.trim();
      }
      if (column.key == 'is_active' ||
          column.key == 'is_available' ||
          column.key == 'is_approved') {
        if (widget.initialRow == null) {
          initialText = '1';
        } else {
          final lower = initialText.toLowerCase();
          initialText =
              (lower == '0' || lower == 'false' || lower.isEmpty) ? '0' : '1';
        }
      } else if (column.key == 'is_featured') {
        if (widget.initialRow == null) {
          initialText = '0';
        } else {
          final lower = initialText.toLowerCase();
          initialText = (lower == '1' || lower == 'true') ? '1' : '0';
        }
      }
      if (column.key == 'status' && widget.menuPath == '/contacts') {
        final String upper = initialText.toUpperCase();
        initialText = <String>{'NEW', 'READ', 'REPLIED', 'ARCHIVED'}
                .contains(upper)
            ? upper
            : 'NEW';
      }
      if (widget.initialRow == null && initialText.isEmpty) {
        if (column.key == 'food_type') initialText = 'FOOD';
        if (column.key == 'apply_to') initialText = 'ALL';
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
  bool _statusIsSuccess = false;
  bool _uploading = false;
  Uint8List? _localPreviewBytes;

  Future<void> _pickFromDevice() async {
    if (_uploading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _statusHint = null;
      _statusIsSuccess = false;
    });
    try {
      final picked = await LocalImagePicker.pickImage();
      if (picked == null || !mounted) return;
      setState(() {
        _uploading = true;
        _localPreviewBytes = picked.bytes;
        _statusHint = 'Đang tải hình ảnh từ máy lên...';
        _statusIsSuccess = false;
      });
      final uploadedUrl = await Api.uploadProductImage(
        filename: picked.filename,
        bytes: picked.bytes,
      );
      if (!mounted) return;
      widget.controller.text = uploadedUrl;
      setState(() {
        _uploading = false;
        _statusHint = 'Đã tải ảnh từ máy lên thành công!';
        _statusIsSuccess = true;
      });
      widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _localPreviewBytes = null;
        _statusHint = '$e';
        _statusIsSuccess = false;
      });
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (text.isEmpty) {
      setState(() {
        _statusHint = 'Bộ nhớ tạm đang trống, hãy sao chép link ảnh trước.';
        _statusIsSuccess = false;
      });
      return;
    }
    widget.controller.text = text;
    setState(() {
      _localPreviewBytes = null;
      _statusHint = null;
      _statusIsSuccess = false;
    });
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
                                  errorBuilder: (_, _, _) => const ColoredBox(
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
      setState(() {
        _localPreviewBytes = null;
        _statusHint = null;
        _statusIsSuccess = false;
      });
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved = Api.resolveMediaUrl(widget.controller.text);

    Widget placeholder() => InkWell(
          onTap: _uploading ? null : _pickFromDevice,
          borderRadius: AppRadius.mdAll,
          child: Container(
            height: 136,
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
                  Icons.add_photo_alternate_outlined,
                  size: 34,
                  color: AppColors.primaryDark,
                ),
                SizedBox(height: 6),
                Text(
                  'Chạm để chọn hình ảnh từ máy',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Hoặc chọn ảnh mẫu / dán link ảnh bên dưới',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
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
        if (_localPreviewBytes != null)
          ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: SizedBox(
              height: 140,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.memory(
                    _localPreviewBytes!,
                    fit: BoxFit.cover,
                  ),
                  if (_uploading)
                    Container(
                      color: Colors.black.withValues(alpha: 0.42),
                      alignment: Alignment.center,
                      child: const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        else if (resolved.isEmpty)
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
                errorBuilder: (_, _, _) => placeholder(),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primarySoft,
                foregroundColor: AppColors.primaryDark,
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
              ),
              onPressed: _uploading ? null : _pickFromDevice,
              icon: _uploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primaryDark,
                      ),
                    )
                  : const Icon(Icons.upload_file_rounded, size: 18),
              label: Text(
                _uploading ? 'Đang tải...' : 'Chọn ảnh từ máy',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
              ),
              onPressed: _uploading ? null : _openSampleGallery,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Chọn ảnh mẫu'),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.minTouchTarget),
              ),
              onPressed: _uploading ? null : _pasteFromClipboard,
              icon: const Icon(Icons.content_paste_rounded, size: 18),
              label: const Text('Dán link ảnh'),
            ),
            if (widget.controller.text.trim().isNotEmpty ||
                _localPreviewBytes != null)
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  minimumSize: const Size(0, AppSpacing.minTouchTarget),
                ),
                onPressed: _uploading
                    ? null
                    : () {
                        widget.controller.clear();
                        setState(() {
                          _localPreviewBytes = null;
                          _statusHint = null;
                          _statusIsSuccess = false;
                        });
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
            style: TextStyle(
              color: _statusIsSuccess ? AppColors.success : AppColors.warning,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextFormField(
          controller: widget.controller,
          onChanged: (_) {
            setState(() {
              _localPreviewBytes = null;
              _statusHint = null;
              _statusIsSuccess = false;
            });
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
