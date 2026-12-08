import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import '../core/category_tree.dart';
import '../core/coupon_helper.dart';
import '../core/format.dart';
import '../core/happy_hour_helper.dart';
import '../core/item_note_helper.dart';
import '../core/realtime_sync.dart';
import '../widgets/common/app_ui.dart';
import '../widgets/confirm_dialog.dart';

class _TablePosDraft {
  final Map<int, _PosCartLine> cart = <int, _PosCartLine>{};
  String? couponCode;
  String note = '';
}

class _PosCartLine {
  final Map<String, dynamic> product;
  int quantity;
  String note;

  _PosCartLine({
    required this.product,
    this.quantity = 1,
  }) : note = '';

  int get productId =>
      int.tryParse('${product['id'] ?? product['product_id'] ?? 0}') ?? 0;
  String get name => '${product['product_name'] ?? 'Món ăn'}';
  double get price =>
      double.tryParse('${product['effective_price'] ?? product['price'] ?? 0}') ??
      0;
  double get taxPercent =>
      (double.tryParse('${product['tax_percent'] ?? 0}') ?? 0).clamp(0.0, 100.0);
  double get lineSubtotal =>
      double.parse((price * quantity).toStringAsFixed(2));
  double get lineTax =>
      double.parse((lineSubtotal * taxPercent / 100.0).toStringAsFixed(2));
  double get lineTotal =>
      double.parse((lineSubtotal + lineTax).toStringAsFixed(2));
}

class SaleLayoutPage extends StatelessWidget {
  final int? initialAreaId;
  final int? initialTableId;

  const SaleLayoutPage({
    super.key,
    this.initialAreaId,
    this.initialTableId,
  });

  @override
  Widget build(BuildContext context) => SaleLayoutView(
        initialAreaId: initialAreaId,
        initialTableId: initialTableId,
      );
}

class SaleLayoutView extends StatefulWidget {
  final int? initialAreaId;
  final int? initialTableId;

  const SaleLayoutView({
    super.key,
    this.initialAreaId,
    this.initialTableId,
  });

  @override
  State<SaleLayoutView> createState() => _SaleLayoutViewState();
}

class _SaleLayoutViewState extends State<SaleLayoutView> {
  static const Map<String, Color> colors = <String, Color>{
    'teal': Color(0xFF059669),
    'indigo': Color(0xFF4F46E5),
    'orange': Color(0xFFD97706),
    'rose': Color(0xFFE11D48),
    'purple': Color(0xFF7C3AED),
    'blue': Color(0xFF0284C7),
  };

  static const Map<String, String> colorLabels = <String, String>{
    'teal': 'Xanh Emerald',
    'indigo': 'Xanh Indigo',
    'orange': 'Vàng mật ong',
    'rose': 'Đỏ san hô',
    'purple': 'Tím hiện đại',
    'blue': 'Xanh biển',
  };

  bool _layoutEditMode = false;
  int _compactTab = 0; // 0: Sơ đồ bàn, 1: Chọn món, 2: Lịch sử đơn
  String _historyStatusFilter = 'ALL';

  List<Map<String, dynamic>> layouts = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> products = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> categories = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> tables = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> areas = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> recentOrders = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> paymentMethods = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> coupons = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> happyHours = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> itemNotes = <Map<String, dynamic>>[];

  final Map<int, Map<String, dynamic>> _openOrderDetails =
      <int, Map<String, dynamic>>{};
  final Set<int> _knownCustomerOrderIds = <int>{};
  bool _initialOrdersLoaded = false;

  int? _selectedAreaId;
  int? _selectedTableId;
  int? _selectedCategoryId;
  bool _onlyQuickButtons = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _orderNoteController = TextEditingController();
  bool _syncingNoteController = false;

  // Cô lập khay nháp món, mã giảm giá và ghi chú theo từng bàn (BUG-07)
  final Map<int, _TablePosDraft> _draftsByTable = <int, _TablePosDraft>{};
  _TablePosDraft get _currentDraft =>
      _draftsByTable.putIfAbsent(_selectedTableId ?? 0, _TablePosDraft.new);
  Map<int, _PosCartLine> get _posCart => _currentDraft.cart;
  String? get _selectedPosCouponCode => _currentDraft.couponCode;
  set _selectedPosCouponCode(String? value) => _currentDraft.couponCode = value;

  final ValueNotifier<int> _billRevision = ValueNotifier<int>(0);

  int page = 1;
  bool loading = true;
  final ScrollController _tablesScrollCtrl = ScrollController();
  bool saving = false;
  bool _submittingPos = false;
  bool _pollingInFlight = false;
  DateTime? _lastSyncAt;

  Timer? _pollTimer;
  StreamSubscription<Map<String, dynamic>>? _realtimeSub;
  bool _isWsConnected = false;

  void _switchSelectedTable(int? nextTableId) {
    if (_selectedTableId == nextTableId) return;
    _currentDraft.note = _orderNoteController.text;
    _selectedTableId = nextTableId;
    _syncingNoteController = true;
    _orderNoteController.text = _currentDraft.note;
    _syncingNoteController = false;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialAreaId != null && widget.initialAreaId! > 0) {
      _selectedAreaId = widget.initialAreaId;
    }
    if (widget.initialTableId != null && widget.initialTableId! > 0) {
      _selectedTableId = widget.initialTableId;
      _compactTab = 1;
    }
    _orderNoteController.addListener(() {
      if (!_syncingNoteController) {
        _currentDraft.note = _orderNoteController.text;
      }
    });
    load();
    _startBackgroundPolling();
    _connectRealtime();
  }

  @override
  void didUpdateWidget(covariant SaleLayoutView oldWidget) {
    super.didUpdateWidget(oldWidget);
    bool changed = false;
    if (widget.initialAreaId != null &&
        widget.initialAreaId! > 0 &&
        widget.initialAreaId != oldWidget.initialAreaId) {
      _selectedAreaId = widget.initialAreaId;
      changed = true;
    }
    if (widget.initialTableId != null &&
        widget.initialTableId! > 0 &&
        widget.initialTableId != oldWidget.initialTableId) {
      _switchSelectedTable(widget.initialTableId);
      _compactTab = 1;
      changed = true;
    }
    if (changed) {
      setState(() {});
      _billRevision.value++;
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _realtimeSub?.cancel();
    _searchController.dispose();
    _orderNoteController.dispose();
    _tablesScrollCtrl.dispose();
    _billRevision.dispose();
    super.dispose();
  }

  void _startBackgroundPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _pollBackgroundSync();
    });
  }

  void _connectRealtime() {
    _realtimeSub?.cancel();
    _realtimeSub = RealtimeSync.instance.listen((_) {
      if (!mounted) return;
      if (!_isWsConnected) {
        setState(() => _isWsConnected = true);
      }
      _pollBackgroundSync();
    });
  }

  List<Map<String, dynamic>> _castMapList(dynamic raw) {
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
        .toList();
  }

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        Api.get('/layout').catchError((_) => <dynamic>[]),
        Api.get('/products').catchError((_) => <dynamic>[]),
        Api.get('/categories').catchError((_) => <dynamic>[]),
        Api.get('/tables').catchError((_) => <dynamic>[]),
        Api.get('/areas').catchError((_) => <dynamic>[]),
        Api.get('/reports/orders').catchError((_) => <dynamic>[]),
        Api.get('/payment-methods').catchError((_) => <dynamic>[]),
        Api.get('/coupons').catchError((_) => <dynamic>[]),
        Api.get('/happy-hours').catchError((_) => <dynamic>[]),
        Api.get('/item-notes').catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      layouts = _castMapList(results[0]);
      products = _castMapList(results[1]);
      categories = _castMapList(results[2]);
      tables = _castMapList(results[3]);
      areas = _castMapList(results[4]);
      recentOrders = _castMapList(results[5]);
      paymentMethods = _castMapList(results[6]);
      coupons = _castMapList(results[7]);
      happyHours = _castMapList(results[8]);
      itemNotes = _castMapList(results[9]);

      await _syncOpenOrderDetails(allowAlert: false);
      _ensureDefaultTableSelected();
      _lastSyncAt = DateTime.now();
    } catch (e) {
      if (mounted) _notify('$e', isError: true);
    } finally {
      if (mounted) {
        setState(() => loading = false);
        _billRevision.value++;
      }
    }
  }

  Future<void> _pollBackgroundSync() async {
    if (!mounted || loading || _pollingInFlight || _submittingPos || saving) {
      return;
    }
    _pollingInFlight = true;
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        Api.get('/tables'),
        Api.get('/reports/orders'),
      ]);
      if (!mounted) return;
      tables = _castMapList(results[0]);
      recentOrders = _castMapList(results[1]);

      final newAlerts =
          await _syncOpenOrderDetails(allowAlert: _initialOrdersLoaded);
      _ensureDefaultTableSelected();
      _lastSyncAt = DateTime.now();

      if (mounted) {
        setState(() {});
        _billRevision.value++;
        for (final alertOrder in newAlerts) {
          _showNewCustomerOrderBanner(alertOrder);
        }
      }
    } catch (_) {
      // Bỏ qua lỗi mạng tạm thời trong lúc đồng bộ ngầm để không làm phiền nhân viên
    } finally {
      _pollingInFlight = false;
    }
  }

  Future<List<Map<String, dynamic>>> _syncOpenOrderDetails({
    required bool allowAlert,
  }) async {
    const activeStatuses = <String>{'OPEN', 'CONFIRMED', 'PREPARING', 'SERVED'};
    final activeIds = <int>{};
    final toFetch = <Map<String, dynamic>>[];
    final newlyDetectedOrderIds = <int>[];

    for (final row in recentOrders) {
      final id = int.tryParse('${row['id'] ?? row['order_id'] ?? ''}');
      final code = '${row['order_code'] ?? ''}'.trim();
      final status = '${row['status'] ?? ''}'.trim().toUpperCase();
      if (id == null || code.isEmpty) continue;

      final isCustomerOpenOrder =
          code.toUpperCase().startsWith('KH-') && status == 'OPEN';
      if (isCustomerOpenOrder && !_knownCustomerOrderIds.contains(id)) {
        _knownCustomerOrderIds.add(id);
        if (allowAlert) {
          newlyDetectedOrderIds.add(id);
        }
      }

      if (activeStatuses.contains(status)) {
        activeIds.add(id);
        final cached = _openOrderDetails[id];
        final cachedStatus = '${cached?['status'] ?? ''}'.trim().toUpperCase();
        final cachedTotal = '${cached?['total_amount'] ?? ''}';
        final rowTotal = '${row['total'] ?? row['total_amount'] ?? ''}';
        if (cached == null ||
            cachedStatus != status ||
            (rowTotal.isNotEmpty && cachedTotal != rowTotal)) {
          toFetch.add(<String, dynamic>{'id': id, 'code': code});
        }
      }
    }

    _openOrderDetails.removeWhere((id, _) => !activeIds.contains(id));

    if (toFetch.isNotEmpty) {
      final details = await Future.wait<Map<String, dynamic>>(
        toFetch.map(
          (item) => Api.getOrderDetail('${item['code']}')
              .catchError((_) => <String, dynamic>{}),
        ),
      );
      for (var i = 0; i < details.length; i++) {
        if (details[i].isNotEmpty) {
          final id = toFetch[i]['id'] as int;
          _openOrderDetails[id] = details[i];
        }
      }
    }

    _initialOrdersLoaded = true;
    return newlyDetectedOrderIds
        .map((id) => _openOrderDetails[id])
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  void _showNewCustomerOrderBanner(Map<String, dynamic> order) {
    if (!mounted) return;
    final tableId = int.tryParse('${order['table_id'] ?? ''}');
    final tableName = '${order['table_name'] ?? 'Bàn #$tableId'}';
    final code = '${order['order_code'] ?? ''}';
    final total = formatMoney(order['total_amount']);

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          backgroundColor: AppColors.navyDark,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Đơn khách mới tại $tableName!',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Mã $code • Tổng $total',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFE2E8F0),
                      ),
                    ),
                  ],
                ),
              ),
              if (tableId != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    if (!mounted) return;
                    setState(() {
                      _switchSelectedTable(tableId);
                      _layoutEditMode = false;
                      _compactTab = 1;
                    });
                    _billRevision.value++;
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF9DBA1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Mở bàn ngay',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
              IconButton(
                tooltip: 'Đóng thông báo',
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: Colors.white70,
                ),
                onPressed: messenger.hideCurrentSnackBar,
              ),
            ],
          ),
        ),
      );
  }

  void _ensureDefaultTableSelected() {
    if (_selectedTableId != null &&
        tables.any((t) => _tableIdOf(t) == _selectedTableId)) {
      return;
    }
    if (_selectedAreaId != null) {
      final inArea = tables
          .where(
            (t) =>
                int.tryParse('${t['area_id'] ?? ''}') == _selectedAreaId &&
                '${t['status'] ?? ''}'.toUpperCase() != 'DISABLED',
          )
          .toList();
      if (inArea.isNotEmpty) {
        _switchSelectedTable(_tableIdOf(inArea.first));
        return;
      }
    }
    if (tables.isNotEmpty) {
      _switchSelectedTable(_tableIdOf(tables.first));
    } else {
      _switchSelectedTable(null);
    }
  }

  int _tableIdOf(Map<String, dynamic> t) =>
      int.tryParse('${t['id'] ?? t['table_id'] ?? 0}') ?? 0;

  int _productIdOf(Map<String, dynamic> p) =>
      int.tryParse('${p['id'] ?? p['product_id'] ?? 0}') ?? 0;

  int _categoryIdOf(Map<String, dynamic> c) =>
      int.tryParse('${c['id'] ?? c['category_id'] ?? 0}') ?? 0;

  int _areaIdOf(Map<String, dynamic> a) =>
      int.tryParse('${a['id'] ?? a['area_id'] ?? 0}') ?? 0;

  String _areaNameFor(int? areaId) {
    if (areaId == null) return '';
    for (final a in areas) {
      if (_areaIdOf(a) == areaId) {
        return '${a['area_name'] ?? ''}';
      }
    }
    return 'Khu #$areaId';
  }

  Map<String, dynamic>? get _selectedTable {
    if (_selectedTableId == null) return null;
    for (final t in tables) {
      if (_tableIdOf(t) == _selectedTableId) return t;
    }
    return null;
  }

  List<Map<String, dynamic>> _ordersForTable(int? tableId) {
    if (tableId == null) return const <Map<String, dynamic>>[];
    final list = _openOrderDetails.values
        .where((o) => int.tryParse('${o['table_id'] ?? ''}') == tableId)
        .toList();
    list.sort(
      (a, b) => (int.tryParse('${a['order_id'] ?? a['id'] ?? 0}') ?? 0)
          .compareTo(int.tryParse('${b['order_id'] ?? b['id'] ?? 0}') ?? 0),
    );
    return list;
  }

  bool _tableHasNewCustomerOrder(int tableId) {
    for (final o in _ordersForTable(tableId)) {
      final code = '${o['order_code'] ?? ''}'.toUpperCase();
      final status = '${o['status'] ?? ''}'.toUpperCase();
      if (code.startsWith('KH-') && status == 'OPEN') {
        return true;
      }
    }
    return false;
  }

  double _savedOrdersTotalForTable(int? tableId) {
    return _ordersForTable(tableId).fold<double>(
      0,
      (sum, o) => sum + (double.tryParse('${o['total_amount'] ?? 0}') ?? 0),
    );
  }

  double get _cartNetSubtotal =>
      _posCart.values.fold<double>(0, (sum, line) => sum + line.lineSubtotal);

  double get _cartTaxAmount =>
      _posCart.values.fold<double>(0, (sum, line) => sum + line.lineTax);

  double get _cartSubtotal =>
      _posCart.values.fold<double>(0, (sum, line) => sum + line.lineTotal);

  int get _cartTotalQty =>
      _posCart.values.fold<int>(0, (sum, line) => sum + line.quantity);

  Map<String, dynamic>? get _selectedPosCoupon =>
      CouponHelper.findByCode(coupons, _selectedPosCouponCode);

  /// Bàn chỉ cho áp thêm mã giảm giá trên phần đơn chưa từng giảm giá trước đó.
  double get _discountEligibleGross {
    double eligible = _cartSubtotal;
    for (final o in _ordersForTable(_selectedTableId)) {
      final disc = double.tryParse('${o['discount_amount'] ?? 0}') ?? 0;
      if (disc <= 0) {
        eligible += double.tryParse('${o['total_amount'] ?? 0}') ?? 0;
      }
    }
    return eligible;
  }

  double get _posCouponDiscount => CouponHelper.calculateDiscount(
        _selectedPosCoupon,
        _discountEligibleGross,
      );

  double get _combinedBillTotal =>
      (_savedOrdersTotalForTable(_selectedTableId) +
              _cartSubtotal -
              _posCouponDiscount)
          .clamp(0.0, double.infinity);

  Map<int, Map<String, dynamic>> get _quickLayoutByProductId {
    final map = <int, Map<String, dynamic>>{};
    final sorted = [...layouts]..sort((a, b) {
        final pa = int.tryParse('${a['page_no'] ?? 1}') ?? 1;
        final pb = int.tryParse('${b['page_no'] ?? 1}') ?? 1;
        if (pa != pb) return pa.compareTo(pb);
        final posA = int.tryParse('${a['position'] ?? 0}') ?? 0;
        final posB = int.tryParse('${b['position'] ?? 0}') ?? 0;
        return posA.compareTo(posB);
      });
    for (final item in sorted) {
      final pid = int.tryParse('${item['product_id'] ?? ''}');
      if (pid != null && !map.containsKey(pid)) {
        map[pid] = item;
      }
    }
    return map;
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final quickMap = _quickLayoutByProductId;
    final q = _searchQuery.trim().toLowerCase();

    final list = products.where((p) {
      final available = p['is_available'];
      if (available == false || available == 0 || '$available' == '0') {
        return false;
      }
      final pid = _productIdOf(p);
      if (_onlyQuickButtons && !quickMap.containsKey(pid)) {
        return false;
      }
      if (_selectedCategoryId != null) {
        final allowedIds = CategoryTree.matchingCategoryIds(
          categories,
          _selectedCategoryId!,
        );
        final pCatId = int.tryParse('${p['category_id'] ?? ''}');
        final pParentId = int.tryParse('${p['parent_category_id'] ?? ''}');
        final matched = (pCatId != null && allowedIds.contains(pCatId)) ||
            (pParentId != null && pParentId == _selectedCategoryId);
        if (!matched) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        final name = '${p['product_name'] ?? ''}'.toLowerCase();
        final code = '${p['product_code'] ?? ''}'.toLowerCase();
        if (!name.contains(q) && !code.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    if (_onlyQuickButtons) {
      list.sort((a, b) {
        final la = quickMap[_productIdOf(a)];
        final lb = quickMap[_productIdOf(b)];
        final pa = int.tryParse('${la?['page_no'] ?? 99}') ?? 99;
        final pb = int.tryParse('${lb?['page_no'] ?? 99}') ?? 99;
        if (pa != pb) return pa.compareTo(pb);
        final posA = int.tryParse('${la?['position'] ?? 999}') ?? 999;
        final posB = int.tryParse('${lb?['position'] ?? 999}') ?? 999;
        return posA.compareTo(posB);
      });
    }
    return list;
  }

  double _availableStockOf(Map<String, dynamic> product) {
    final raw = product['available_stock'] ?? product['stock_quantity'];
    if (raw == null) return 999999;
    return double.tryParse('$raw') ?? 0;
  }

  void _addToCart(Map<String, dynamic> product) {
    if (_selectedTableId == null) {
      _notify('Vui lòng chọn bàn trước khi thêm món.', isError: true);
      return;
    }
    final pid = _productIdOf(product);
    if (pid <= 0) return;

    final maxStock = _availableStockOf(product);
    final currentQty = _posCart[pid]?.quantity ?? 0;
    if (maxStock <= 0) {
      _notify(
        'Món "${product['product_name'] ?? 'Món ăn'}" hiện đã hết hàng trong kho.',
        isError: true,
      );
      return;
    }
    if (currentQty + 1 > maxStock) {
      final maxLabel = maxStock == maxStock.roundToDouble()
          ? '${maxStock.toInt()}'
          : '$maxStock';
      _notify(
        'Món "${product['product_name'] ?? 'Món ăn'}" chỉ còn $maxLabel phần khả dụng.',
        isError: true,
      );
      return;
    }

    final hhEval = HappyHourHelper.evaluateLocal(happyHours);
    final hhApplies = hhEval.active != null &&
        HappyHourHelper.appliesToProduct(hhEval.active, pid);
    final hhPct = !hhApplies
        ? 0.0
        : (double.tryParse('${hhEval.active!['discount_percent'] ?? 0}') ?? 0);
    final basePrice = double.tryParse('${product['price'] ?? 0}') ?? 0;
    final enriched = <String, dynamic>{
      ...product,
      'effective_price': HappyHourHelper.applyDiscount(basePrice, hhPct),
    };
    setState(() {
      final existing = _posCart[pid];
      if (existing != null) {
        existing.quantity += 1;
      } else {
        _posCart[pid] = _PosCartLine(product: enriched, quantity: 1);
      }
    });
    _billRevision.value++;
  }

  void _updateCartQty(int productId, int delta) {
    final existing = _posCart[productId];
    if (existing == null) return;
    if (delta > 0) {
      final maxStock = _availableStockOf(existing.product);
      if (existing.quantity + delta > maxStock) {
        final maxLabel = maxStock == maxStock.roundToDouble()
            ? '${maxStock.toInt()}'
            : '$maxStock';
        _notify(
          'Món "${existing.name}" chỉ còn tối đa $maxLabel phần trong kho.',
          isError: true,
        );
        return;
      }
    }
    setState(() {
      existing.quantity += delta;
      if (existing.quantity <= 0) {
        _posCart.remove(productId);
      }
    });
    _billRevision.value++;
  }

  Future<void> _editCartLineNote(_PosCartLine line) async {
    final suggestions = ItemNoteHelper.suggestionsForProduct(
      product: line.product,
      allItemNotes: itemNotes,
      categories: categories,
    );
    final saved = await showSmartItemNoteDialog(
      context,
      itemName: line.name,
      initialNote: line.note,
      suggestions: suggestions,
    );
    if (saved == null || !mounted) return;
    setState(() => line.note = saved);
    _billRevision.value++;
  }

  Future<void> _saveCurrentOrderToTable() async {
    if (_submittingPos) return;
    final table = _selectedTable;
    if (table == null) {
      _notify('Vui lòng chọn bàn cần lưu đơn.', isError: true);
      return;
    }
    if (_posCart.isEmpty) {
      _notify('Chưa có món mới nào trong khay tạm tính để lưu.', isError: true);
      return;
    }

    final tableId = _tableIdOf(table);
    setState(() => _submittingPos = true);
    _billRevision.value++;
    try {
      final itemsPayload = _posCart.values
          .map(
            (line) => <String, dynamic>{
              'product_id': line.productId,
              'quantity': line.quantity,
              if (line.note.trim().isNotEmpty) 'note': line.note.trim(),
            },
          )
          .toList();
      final orderNote = _orderNoteController.text.trim();
      final couponToSave = (_selectedPosCouponCode ?? '').trim();
      final canApplyOnNewCart = couponToSave.isNotEmpty &&
          (_selectedPosCoupon == null ||
              _cartSubtotal + 0.001 >=
                  CouponHelper.minOrderOf(_selectedPosCoupon!));
      final created = await Api.createPosOrder(
        tableId: tableId,
        items: itemsPayload,
        note: orderNote.isEmpty ? 'Nhân viên gọi thêm món tại POS' : orderNote,
        couponCode: canApplyOnNewCart ? couponToSave : null,
      );

      final createdId = int.tryParse('${created['id'] ?? created['order_id']}');
      if (createdId != null) {
        _knownCustomerOrderIds.add(createdId);
      }

      _posCart.clear();
      if (canApplyOnNewCart) {
        _selectedPosCouponCode = null;
      }
      _currentDraft.note = '';
      _orderNoteController.clear();
      await _reloadPosStateAfterMutation();
      _notify('Đã lưu đơn vào ${table['table_name']} thành công!');
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _submittingPos = false);
        _billRevision.value++;
      }
    }
  }

  Future<void> _changeTableStatusQuick(
    Map<String, dynamic> table,
    String newStatus,
  ) async {
    final id = _tableIdOf(table);
    if (id <= 0) return;
    setState(() => _submittingPos = true);
    try {
      await Api.put('/tables/$id/status', <String, dynamic>{
        'status': newStatus,
      });
      await _reloadPosStateAfterMutation();
      _notify('Đã cập nhật trạng thái ${table['table_name']}.');
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _submittingPos = false);
        _billRevision.value++;
      }
    }
  }

  Future<void> _checkoutAndClearTable({bool closeSheet = false}) async {
    final table = _selectedTable;
    if (table == null) {
      _notify('Vui lòng chọn bàn để thanh toán.', isError: true);
      return;
    }
    final tableId = _tableIdOf(table);
    final activeOrders = _ordersForTable(tableId);
    final hasSavedItemsOrAmount =
        _savedOrdersTotalForTable(tableId) > 0 ||
        activeOrders.any(
          (o) => ((o['items'] as List?)?.isNotEmpty ?? false),
        );

    if (_posCart.isEmpty && !hasSavedItemsOrAmount) {
      final currentStatus = '${table['status'] ?? ''}'.toUpperCase();
      if (currentStatus != 'AVAILABLE' || activeOrders.isNotEmpty) {
        final release = await confirmAction(
          context,
          title: tr(
            '${td(table['table_name'])} freigeben?',
            'Release ${td(table['table_name'])}?',
            'Giải phóng ${table['table_name']}?',
          ),
          message: tr(
            'Für diesen Tisch wurden noch keine Speisen bestellt. Möchten Sie den Tisch wieder als Frei markieren?',
            'No dishes have been ordered for this table yet. Would you like to mark this table as Available?',
            'Bàn này chưa có món ăn nào trong hóa đơn. Bạn có muốn chuyển bàn về trạng thái Bàn trống không?',
          ),
          confirmLabel: tr(
            'Als Frei markieren',
            'Mark Available',
            'Chuyển về Bàn trống',
          ),
          icon: Icons.cleaning_services_rounded,
        );
        if (release) {
          await _changeTableStatusQuick(table, 'AVAILABLE');
          if (closeSheet && mounted) Navigator.of(context).pop();
        }
      } else {
        _notify(
          tr(
            'Noch keine Speisen zum Bezahlen an diesem Tisch.',
            'No dishes on this table to check out yet.',
            'Bàn chưa có món ăn nào để thanh toán.',
          ),
          isError: true,
        );
      }
      return;
    }

    final methods = paymentMethods.isNotEmpty
        ? paymentMethods
        : <Map<String, dynamic>>[
            <String, dynamic>{'id': 1, 'method_name': 'Tiền mặt'},
          ];
    int selectedMethodId =
        int.tryParse('${methods.first['id'] ?? methods.first['method_id']}') ??
            1;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.successBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.payments_rounded,
                          color: AppTheme.success,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Thanh toán ${table['table_name']}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              '${activeOrders.length} đơn đang mở${_posCart.isNotEmpty ? ' + $_cartTotalQty món mới' : ''}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primarySoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'TỔNG CẦN THU',
                            style: TextStyle(
                              color: AppTheme.primaryDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            formatMoney(_combinedBillTotal),
                            style: const TextStyle(
                              color: AppTheme.primaryDark,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Chọn hình thức thanh toán',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: methods.map((m) {
                      final mid =
                          int.tryParse('${m['id'] ?? m['method_id'] ?? 1}') ??
                              1;
                      final selected = mid == selectedMethodId;
                      final mName = '${m['method_name'] ?? 'Thanh toán'}';
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () =>
                            setDialogState(() => selectedMethodId = mid),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.primarySoft
                                : AppTheme.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  selected ? AppTheme.primary : AppTheme.border,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 18,
                                color: selected
                                    ? AppTheme.primary
                                    : AppTheme.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                mName,
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: selected
                                      ? AppTheme.primaryDark
                                      : AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Hủy'),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(ctx, true),
                          icon:
                              const Icon(Icons.check_circle_rounded, size: 19),
                          label: const Text('Xác nhận thu tiền'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (confirmed != true) return;

    setState(() => _submittingPos = true);
    _billRevision.value++;
    try {
      String? pendingCoupon = (_selectedPosCouponCode ?? '').trim();
      if (pendingCoupon.isEmpty) pendingCoupon = null;

      if (_posCart.isNotEmpty && activeOrders.isEmpty) {
        final orderNote = _orderNoteController.text.trim();
        final newOrder = await Api.createPosOrder(
          tableId: tableId,
          items: _posCart.values
              .map(
                (e) => <String, dynamic>{
                  'product_id': e.productId,
                  'quantity': e.quantity,
                  if (e.note.trim().isNotEmpty) 'note': e.note.trim(),
                },
              )
              .toList(),
          note: orderNote.isEmpty ? 'Thanh toán trực tiếp tại POS' : orderNote,
          checkoutMethodId: selectedMethodId,
          couponCode: pendingCoupon,
        );
        final newOrderId =
            int.tryParse('${newOrder['id'] ?? newOrder['order_id'] ?? ''}');
        if (newOrderId != null) {
          _knownCustomerOrderIds.add(newOrderId);
        }
      } else {
        if (_posCart.isNotEmpty) {
          final orderNote = _orderNoteController.text.trim();
          final merged = await Api.createPosOrder(
            tableId: tableId,
            items: _posCart.values
                .map(
                  (e) => <String, dynamic>{
                    'product_id': e.productId,
                    'quantity': e.quantity,
                    if (e.note.trim().isNotEmpty) 'note': e.note.trim(),
                  },
                )
                .toList(),
            note: orderNote.isEmpty ? 'Gọi thêm món trước thanh toán' : orderNote,
          );
          final mid = int.tryParse('${merged['id'] ?? merged['order_id'] ?? ''}');
          if (mid != null) {
            _knownCustomerOrderIds.add(mid);
          }
          _posCart.clear();
          _currentDraft.note = '';
          _orderNoteController.clear();
        }
        await Api.checkoutTable(
          tableId,
          selectedMethodId,
          couponCode: pendingCoupon,
        );
      }

      _posCart.clear();
      _selectedPosCouponCode = null;
      _currentDraft.note = '';
      _orderNoteController.clear();
      await _reloadPosStateAfterMutation();

      if (closeSheet && mounted) {
        Navigator.of(context).pop();
      }
      _notify(
        'Đã hoàn tất thanh toán ${table['table_name']} và giải phóng bàn trống!',
      );
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _submittingPos = false);
        _billRevision.value++;
      }
    }
  }

  Future<void> _reloadPosStateAfterMutation() async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      Api.get('/tables').catchError((_) => tables),
      Api.get('/reports/orders').catchError((_) => recentOrders),
      Api.get('/products').catchError((_) => products),
      Api.get('/layout').catchError((_) => layouts),
    ]);
    if (!mounted) return;
    tables = _castMapList(results[0]);
    recentOrders = _castMapList(results[1]);
    products = _castMapList(results[2]);
    layouts = _castMapList(results[3]);
    await _syncOpenOrderDetails(allowAlert: false);
    _ensureDefaultTableSelected();
    _lastSyncAt = DateTime.now();
    if (mounted) {
      setState(() {});
      _billRevision.value++;
    }
  }

  // ======================= LOGIC BỐ TRÍ NÚT BÁN (/layout) =======================

  List<Map<String, dynamic>> get _pageLayouts {
    final items = layouts
        .where((e) => (int.tryParse('${e['page_no'] ?? 1}') ?? 1) == page)
        .toList();
    items.sort(
      (a, b) => (int.tryParse('${a['position'] ?? 0}') ?? 0)
          .compareTo(int.tryParse('${b['position'] ?? 0}') ?? 0),
    );
    return items;
  }

  Map<String, dynamic>? _findProductById(dynamic productId) {
    final pid = int.tryParse('$productId');
    if (pid == null) return null;
    for (final p in products) {
      if (_productIdOf(p) == pid) return p;
    }
    return null;
  }

  Future<void> addProductToLayout() async {
    if (products.isEmpty) {
      _notify('Chưa có mặt hàng nào để gắn lên màn hình bán.', isError: true);
      return;
    }
    int selectedProductId = _productIdOf(products.first);
    String selectedColor = colors.keys.first;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Thêm nút bán nhanh • Trang $page'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selectedProductId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Chọn món ăn / đồ uống',
                    prefixIcon: Icon(Icons.fastfood_outlined),
                  ),
                  items: products
                      .map(
                        (p) => DropdownMenuItem<int>(
                          value: _productIdOf(p),
                          child: Text(
                            '${p['product_name']} (${formatMoney(p['price'])})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setDialogState(() => selectedProductId = v);
                    }
                  },
                ),
                const SizedBox(height: 18),
                const Text(
                  'Chọn màu nút hiển thị',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: colors.entries.map((entry) {
                    final active = entry.key == selectedColor;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () =>
                          setDialogState(() => selectedColor = entry.key),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: entry.value.withValues(
                            alpha: active ? 0.16 : 0.08,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active ? entry.value : AppTheme.border,
                            width: active ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 7,
                              backgroundColor: entry.value,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              colorLabels[entry.key] ?? entry.key,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Thêm nút'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    setState(() => saving = true);
    try {
      final pageItems = _pageLayouts;
      final maxPos = pageItems.isEmpty
          ? 0
          : pageItems
              .map((e) => int.tryParse('${e['position'] ?? 0}') ?? 0)
              .reduce((a, b) => a > b ? a : b);
      await Api.post('/layout', <String, dynamic>{
        'product_id': selectedProductId,
        'page_no': page,
        'position': maxPos + 1,
        'color': selectedColor,
      });
      layouts = _castMapList(await Api.get('/layout'));
      if (mounted) setState(() {});
      _notify('Đã thêm nút bán nhanh vào Trang $page.');
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> moveLayoutItem(int index, int delta) async {
    final items = [..._pageLayouts];
    final target = index + delta;
    if (target < 0 || target >= items.length) return;
    final moved = items.removeAt(index);
    items.insert(target, moved);
    final ids = items
        .map((e) => int.tryParse('${e['id'] ?? e['layout_id']}'))
        .whereType<int>()
        .toList();

    setState(() => saving = true);
    try {
      await Api.put('/layout/reorder', <String, dynamic>{
        'page_no': page,
        'ids': ids,
      });
      layouts = _castMapList(await Api.get('/layout'));
      if (mounted) setState(() {});
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> updateLayoutColor(
    Map<String, dynamic> item,
    String colorKey,
  ) async {
    final id = item['id'] ?? item['layout_id'];
    if (id == null) return;
    setState(() => saving = true);
    try {
      await Api.put('/layout/$id', <String, dynamic>{
        'product_id': item['product_id'],
        'page_no': item['page_no'] ?? page,
        'position': item['position'] ?? 1,
        'color': colorKey,
      });
      layouts = _castMapList(await Api.get('/layout'));
      if (mounted) setState(() {});
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> removeLayoutItem(Map<String, dynamic> item) async {
    final id = item['id'] ?? item['layout_id'];
    if (id == null) return;
    final prod = _findProductById(item['product_id']);
    final ok = await confirmAction(
      context,
      title: 'Gỡ nút bán nhanh?',
      message:
          'Gỡ nút "${prod?['product_name'] ?? 'Món #${item['product_id']}'}" khỏi Trang $page? (Mặt hàng gốc trong thực đơn vẫn được giữ nguyên).',
      confirmLabel: 'Gỡ nút',
      isDanger: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;

    setState(() => saving = true);
    try {
      await Api.delete('/layout/$id');
      layouts = _castMapList(await Api.get('/layout'));
      if (mounted) setState(() {});
      _notify('Đã gỡ nút khỏi màn hình bán.');
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppTheme.danger : AppTheme.success,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  // ======================= UI HELPERS & BUILD =======================

  String _formatSyncTime(DateTime? dt) {
    if (dt == null) return '--:--:--';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  ({Color color, Color bg, String label, IconData icon}) _tableVisual(
    Map<String, dynamic> table,
  ) {
    final tid = _tableIdOf(table);
    if (_tableHasNewCustomerOrder(tid)) {
      return (
        color: AppTheme.waitingCustomer,
        bg: AppTheme.waitingCustomerBg,
        label: tr('Neue Gästebestellung!', 'New Guest Order!', 'Đơn khách mới!'),
        icon: Icons.notifications_active_rounded,
      );
    }
    final status = '${table['status'] ?? 'AVAILABLE'}'.toUpperCase();
    switch (status) {
      case 'OCCUPIED':
        return (
          color: AppTheme.tableOccupied,
          bg: AppTheme.dangerBg,
          label: tr('Besetzt', 'Occupied', 'Đang có khách'),
          icon: Icons.restaurant_rounded,
        );
      case 'RESERVED':
        return (
          color: AppTheme.tableReserved,
          bg: AppTheme.tableReservedBg,
          label: tr('Reserviert', 'Reserved', 'Đã đặt trước'),
          icon: Icons.event_seat_rounded,
        );
      case 'DISABLED':
        return (
          color: AppTheme.textMuted,
          bg: AppTheme.surfaceAlt,
          label: tr('Pausiert', 'Paused', 'Tạm ngưng'),
          icon: Icons.block_rounded,
        );
      default:
        return (
          color: AppTheme.tableAvailable,
          bg: AppTheme.successBg,
          label: tr('Frei', 'Available', 'Bàn trống'),
          icon: Icons.check_circle_outline_rounded,
        );
    }
  }

  void _openMobileBillSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.86,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollCtrl) => Container(
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: ValueListenableBuilder<int>(
              valueListenable: _billRevision,
              builder: (_, _, _) => _buildBillPanel(
                isSheet: true,
                scrollController: scrollCtrl,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const AppLoading(
        message: 'Đang tải sơ đồ bàn và thực đơn POS...',
      );
    }

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final billPanelWidth = constraints.maxWidth >= 1220 ? 404.0 : 352.0;

        return Column(
          children: [
            _buildTopControlBar(
              isSmall: constraints.maxWidth < 720,
              isWide: isWide,
            ),
            if (saving || _submittingPos) const LinearProgressIndicator(),
            Expanded(
              child: _layoutEditMode
                  ? _buildLayoutEditorBody(constraints.maxWidth)
                  : isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _compactTab == 1
                                  ? _buildMenuPickerSection(showTableBar: true)
                                  : _buildTableMapSection(),
                            ),
                            Container(
                              width: billPanelWidth,
                              margin: const EdgeInsets.fromLTRB(6, 12, 14, 14),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: AppRadius.xlAll,
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppShadows.md,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _buildBillPanel(),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Container(
                              color: AppColors.surface,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md - 2,
                                AppSpacing.xs,
                                AppSpacing.md - 2,
                                AppSpacing.sm + 2,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: SegmentedButton<int>(
                                      showSelectedIcon: false,
                                      style: const ButtonStyle(
                                        visualDensity: VisualDensity.compact,
                                        padding: WidgetStatePropertyAll(
                                          EdgeInsets.symmetric(horizontal: 6),
                                        ),
                                      ),
                                      segments: [
                                        ButtonSegment<int>(
                                          value: 0,
                                          label: Text(
                                            'Bàn (${tables.length})',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const ButtonSegment<int>(
                                          value: 1,
                                          label: Text(
                                            'Chọn món',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        ButtonSegment<int>(
                                          value: 2,
                                          label: Text(
                                            'Đơn (${recentOrders.length})',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                      selected: <int>{_compactTab},
                                      onSelectionChanged: (v) {
                                        FocusManager.instance.primaryFocus
                                            ?.unfocus();
                                        setState(() => _compactTab = v.first);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1),
                            Expanded(
                              child: _compactTab == 0
                                  ? _buildTableMapSection()
                                  : _compactTab == 1
                                      ? _buildMenuPickerSection(
                                          showTableBar: true,
                                        )
                                      : _buildRecentOrdersSection(),
                            ),
                            if (!keyboardOpen) _buildCompactBottomBillBar(),
                          ],
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopControlBar({
    required bool isSmall,
    required bool isWide,
  }) {
    final newCustomerCount = tables
        .where((t) => _tableHasNewCustomerOrder(_tableIdOf(t)))
        .length;
    final activeTableCount = tables
        .where((t) => '${t['status'] ?? ''}'.toUpperCase() != 'DISABLED')
        .length;
    final activeDishCount = products.where((p) {
      final available = p['is_available'];
      return !(available == false || available == 0 || '$available' == '0');
    }).length;

    if (isSmall) {
      return Container(
        color: AppColors.surface,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md - 2,
          AppSpacing.sm,
          AppSpacing.md - 2,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AppStatusChip(
                      label: _isWsConnected
                          ? 'Trực tuyến · ${_formatSyncTime(_lastSyncAt)}'
                          : 'Đồng bộ 5s · ${_formatSyncTime(_lastSyncAt)}',
                      color: AppColors.success,
                      backgroundColor: AppColors.successBg,
                      showDot: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Tooltip(
                  message: _layoutEditMode
                      ? 'Quay lại Bán hàng POS'
                      : 'Bố trí nút bán',
                  child: IconButton.outlined(
                    onPressed: () =>
                        setState(() => _layoutEditMode = !_layoutEditMode),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(
                        AppSpacing.minTouchTarget,
                        AppSpacing.minTouchTarget,
                      ),
                      backgroundColor: _layoutEditMode
                          ? AppColors.primarySoft
                          : AppColors.surface,
                      side: BorderSide(
                        color: _layoutEditMode
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                    icon: Icon(
                      _layoutEditMode
                          ? Icons.point_of_sale_rounded
                          : Icons.dashboard_customize_outlined,
                      size: 20,
                      color: _layoutEditMode
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                IconButton.outlined(
                  tooltip: 'Làm mới dữ liệu POS',
                  onPressed: loading ? null : load,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            if (newCustomerCount > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md - 4,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.waitingCustomerBg,
                  borderRadius: AppRadius.smAll,
                  border: Border.all(
                    color: AppColors.waitingCustomer.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_rounded,
                      size: 16,
                      color: AppColors.waitingCustomer,
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Expanded(
                      child: Text(
                        '$newCustomerCount bàn có đơn khách mới',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.waitingCustomer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (isWide)
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment<String>(
                      value: 'TABLES',
                      icon: const Icon(
                        Icons.table_restaurant_rounded,
                        size: 18,
                      ),
                      label: Text(
                        tr(
                          'Tische ($activeTableCount)',
                          'Tables ($activeTableCount)',
                          'Bàn ($activeTableCount)',
                        ),
                      ),
                    ),
                    ButtonSegment<String>(
                      value: 'MENU',
                      icon: const Icon(
                        Icons.restaurant_menu_rounded,
                        size: 18,
                      ),
                      label: Text(
                        tr(
                          'Speisen ($activeDishCount)',
                          'Menu ($activeDishCount)',
                          'Món ($activeDishCount)',
                        ),
                      ),
                    ),
                    ButtonSegment<String>(
                      value: 'LAYOUT',
                      icon: const Icon(
                        Icons.dashboard_customize_outlined,
                        size: 18,
                      ),
                      label: Text(
                        tr(
                          'Schnelltasten',
                          'Quick Buttons',
                          'Bố trí nút bán',
                        ),
                      ),
                    ),
                  ],
                  selected: <String>{
                    _layoutEditMode
                        ? 'LAYOUT'
                        : (_compactTab == 1 ? 'MENU' : 'TABLES'),
                  },
                  onSelectionChanged: (s) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() {
                      final mode = s.first;
                      if (mode == 'LAYOUT') {
                        _layoutEditMode = true;
                      } else if (mode == 'MENU') {
                        _layoutEditMode = false;
                        _compactTab = 1;
                      } else {
                        _layoutEditMode = false;
                        _compactTab = 0;
                      }
                    });
                  },
                )
              else
                OutlinedButton.icon(
                  onPressed: () =>
                      setState(() => _layoutEditMode = !_layoutEditMode),
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        _layoutEditMode ? AppColors.primarySoft : null,
                    side: BorderSide(
                      color: _layoutEditMode
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 38),
                  ),
                  icon: Icon(
                    _layoutEditMode
                        ? Icons.table_restaurant_rounded
                        : Icons.dashboard_customize_outlined,
                    size: 18,
                    color: _layoutEditMode
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
                  label: Text(
                    _layoutEditMode ? 'Quay lại Bàn & Món' : 'Bố trí nút bán',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _layoutEditMode
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              if (newCustomerCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.waitingCustomerBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppTheme.waitingCustomer.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        size: 16,
                        color: AppTheme.waitingCustomer,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$newCustomerCount bàn có đơn khách mới',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.waitingCustomer,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isWsConnected
                          ? '${tr('Live', 'Live', 'Trực tuyến')} • ${_formatSyncTime(_lastSyncAt)}'
                          : '${tr('Auto 5s', 'Auto 5s', 'Tự động 5s')} • ${_formatSyncTime(_lastSyncAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.success,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: loading ? null : load,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 38),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: Text(td('Làm mới')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTableMapSection() {
    final visibleTables = tables.where((t) {
      if ('${t['status'] ?? ''}'.toUpperCase() == 'DISABLED') return false;
      if (_selectedAreaId != null &&
          int.tryParse('${t['area_id'] ?? ''}') != _selectedAreaId) {
        return false;
      }
      return true;
    }).toList();

    int availCount = 0;
    int occCount = 0;
    int resCount = 0;
    for (final t in visibleTables) {
      final st = '${t['status'] ?? 'AVAILABLE'}'.toUpperCase();
      if (st == 'OCCUPIED') {
        occCount++;
      } else if (st == 'RESERVED') {
        resCount++;
      } else {
        availCount++;
      }
    }

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.table_restaurant_rounded,
                        size: 19,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        tr('Tischplan', 'Dining Table Map', 'Sơ đồ bàn phục vụ'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  _statusDotLegend(
                    AppTheme.tableAvailable,
                    '${tr('Frei', 'Free', 'Trống')} ($availCount)',
                  ),
                  _statusDotLegend(
                    AppTheme.tableOccupied,
                    '${tr('Besetzt', 'Occupied', 'Có khách')} ($occCount)',
                  ),
                  if (resCount > 0)
                    _statusDotLegend(
                      AppTheme.tableReserved,
                      '${tr('Reserviert', 'Reserved', 'Đặt trước')} ($resCount)',
                    ),
                ],
              ),
              if (areas.isNotEmpty)
                AppFilterPicker<int?>(
                  title: tr('Bereich wählen', 'Select area', 'Chọn khu vực bàn'),
                  prefixLabel: td('Khu vực'),
                  icon: Icons.map_outlined,
                  scrollableDesktop: true,
                  value: _selectedAreaId,
                  options: <AppFilterOption<int?>>[
                    AppFilterOption<int?>(
                      value: null,
                      label: tr('Alle Bereiche', 'All Areas', 'Tất cả khu vực'),
                    ),
                    for (final a in areas)
                      AppFilterOption<int?>(
                        value: _areaIdOf(a),
                        label: td(a['area_name']),
                      ),
                  ],
                  onChanged: (int? next) =>
                      setState(() => _selectedAreaId = next),
                ),
            ],
          ),
        ],
      ),
    );

    if (visibleTables.isEmpty) {
      final emptyBox = Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.mdAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(
                Icons.table_bar_outlined,
                size: 18,
                color: AppTheme.textMuted,
              ),
              Text(
                _selectedAreaId != null
                    ? 'Chưa có bàn nào trong khu vực này.'
                    : 'Chưa có bàn phục vụ khả dụng.',
                style: const TextStyle(color: AppTheme.textMuted),
              ),
              if (_selectedAreaId != null)
                TextButton.icon(
                  onPressed: () => setState(() => _selectedAreaId = null),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
                  label: const Text('Xem tất cả khu vực'),
                ),
            ],
          ),
        ),
      );

      return Container(
        color: AppTheme.background,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            header,
            emptyBox,
          ],
        ),
      );
    }

    return Container(
      color: AppTheme.background,
      child: LayoutBuilder(
        builder: (context, tableBox) {
          final cols = tableBox.maxWidth >= 980
              ? 5
              : tableBox.maxWidth >= 720
                  ? 4
                  : tableBox.maxWidth >= 500
                      ? 3
                      : 2;
          final availableWidth = tableBox.maxWidth - 32 - (cols - 1) * 12;
          final cardWidth =
              availableWidth > 120 ? availableWidth / cols : 150.0;

          return Scrollbar(
            controller: _tablesScrollCtrl,
            child: ListView(
              controller: _tablesScrollCtrl,
              padding: const EdgeInsets.only(bottom: 20),
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: visibleTables
                        .map(
                          (t) => SizedBox(
                            width: cardWidth,
                            height: 122,
                            child: _buildTableCard(t),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statusDotLegend(Color color, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      );

  Widget _buildTableCard(Map<String, dynamic> table) {
    final tid = _tableIdOf(table);
    final selected = tid == _selectedTableId;
    final visual = _tableVisual(table);
    final tableTotal = _savedOrdersTotalForTable(tid);
    final areaName = _areaNameFor(int.tryParse('${table['area_id'] ?? ''}'));
    final capacity = table['capacity'] ?? 4;

    final tableName = td(table['table_name'] ?? 'Bàn #$tid');
    final seatsWord = tr('Plätze', 'seats', 'ghế');
    final trArea = td(areaName);
    final subtitleText =
        trArea.isEmpty ? '$capacity $seatsWord' : '$trArea • $capacity $seatsWord';

    return Tooltip(
      message: '$tableName • $subtitleText • ${visual.label}',
      waitDuration: const Duration(milliseconds: 350),
      child: Material(
        color: selected ? AppTheme.surface : visual.bg.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              _switchSelectedTable(tid);
              _compactTab = 1;
            });
            _billRevision.value++;
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? AppTheme.primary
                    : visual.color.withValues(alpha: 0.45),
                width: selected ? 2.4 : 1.2,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        tableName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.6,
                          height: 1.18,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(visual.icon, size: 16, color: visual.color),
                  ],
                ),
                Text(
                  subtitleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.2,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: visual.bg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tableTotal > 0 ? formatMoney(tableTotal) : visual.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: visual.color,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTableContextBar() {
    final table = _selectedTable;
    final tid = table == null ? null : _tableIdOf(table);
    final visual = table == null ? null : _tableVisual(table);
    final areaName = table == null
        ? ''
        : _areaNameFor(int.tryParse('${table['area_id'] ?? ''}'));
    final capacity = table?['capacity'] ?? 4;
    final tableTotal = _savedOrdersTotalForTable(tid);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: visual?.bg ?? AppColors.primarySoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              Icons.table_restaurant_rounded,
              size: 17,
              color: visual?.color ?? AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  table == null
                      ? tr(
                          'Kein Tisch ausgewählt',
                          'No table selected',
                          'Chưa chọn bàn phục vụ',
                        )
                      : '${tr('Aktiver Tisch', 'Ordering for', 'Đang gọi món')}: ${td(table['table_name'])}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (table != null)
                  Text(
                    areaName.isEmpty
                        ? '$capacity ${tr('Plätze', 'seats', 'ghế')}'
                        : '${td(areaName)} • $capacity ${tr('Plätze', 'seats', 'ghế')}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (visual != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: visual.bg,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      tableTotal > 0 ? formatMoney(tableTotal) : visual.label,
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w800,
                        color: visual.color,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() => _compactTab = 0);
            },
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              backgroundColor: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 34),
            ),
            icon: const Icon(Icons.swap_horiz_rounded, size: 16),
            label: Text(
              tr('Tisch wechseln', 'Switch Table', 'Đổi bàn'),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuPickerSection({bool showTableBar = false}) {
    final quickMap = _quickLayoutByProductId;
    final items = _filteredProducts;
    final hhEval = HappyHourHelper.evaluateLocal(happyHours);

    return Container(
      color: AppTheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showTableBar) ...[
                  _buildActiveTableContextBar(),
                  const SizedBox(height: 10),
                ],
                HappyHourBanner(
                  activeHappyHour: hhEval.active,
                  todayHappyHours: hhEval.todayList,
                ),
                Row(
                  children: [
                    Expanded(
                      child: AppSearchBar(
                        controller: _searchController,
                        hintText: tr(
                          'Gerichtsname oder Code suchen...',
                          'Search item name or code...',
                          'Tìm nhanh tên món hoặc mã món...',
                        ),
                        onChanged: (v) => setState(() => _searchQuery = v),
                        onClear: () => setState(() => _searchQuery = ''),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    AppStatusChip.count(
                      tr('${items.length} Artikel', '${items.length} items', '${items.length} món'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppFilterPicker<String>(
                  title: tr('Kategorie wählen', 'Select category', 'Chọn danh mục món ăn'),
                  prefixLabel: tr('Kategorie', 'Category', 'Danh mục'),
                  icon: Icons.restaurant_menu_rounded,
                  scrollableDesktop: true,
                  value: _onlyQuickButtons
                      ? 'QUICK'
                      : (_selectedCategoryId == null
                          ? 'ALL'
                          : 'CAT_$_selectedCategoryId'),
                  options: <AppFilterOption<String>>[
                    AppFilterOption<String>(
                      value: 'ALL',
                      label: tr('Alle Speisen', 'All Items', 'Tất cả món'),
                    ),
                    if (quickMap.isNotEmpty)
                      AppFilterOption<String>(
                        value: 'QUICK',
                        label: tr(
                          'Schnelltasten (${quickMap.length})',
                          'Quick Buttons (${quickMap.length})',
                          'Nút bán nhanh (${quickMap.length})',
                        ),
                        icon: Icons.bolt_rounded,
                      ),
                    for (final c in CategoryTree.sortTreeOrder(categories))
                      AppFilterOption<String>(
                        value: 'CAT_${_categoryIdOf(c)}',
                        label: CategoryTree.parentIdOf(c) != null
                            ? '↳ ${td(c['category_name'])}'
                            : td(c['category_name']),
                      ),
                  ],
                  onChanged: (String picked) => setState(() {
                    if (picked == 'ALL') {
                      _onlyQuickButtons = false;
                      _selectedCategoryId = null;
                    } else if (picked == 'QUICK') {
                      _onlyQuickButtons = true;
                      _selectedCategoryId = null;
                    } else if (picked.startsWith('CAT_')) {
                      _onlyQuickButtons = false;
                      _selectedCategoryId = int.tryParse(picked.substring(4));
                    }
                  }),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: items.isEmpty
                ? AppEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Không tìm thấy món ăn phù hợp',
                    subtitle: _searchQuery.trim().isNotEmpty
                        ? 'Không có món nào khớp với "${_searchQuery.trim()}".'
                        : 'Danh mục đang chọn hiện chưa có món khả dụng.',
                    actionLabel: (_searchQuery.trim().isNotEmpty ||
                            _selectedCategoryId != null ||
                            _onlyQuickButtons)
                        ? 'Xóa bộ lọc'
                        : null,
                    actionIcon: Icons.filter_alt_off_rounded,
                    secondaryAction: true,
                    onAction: (_searchQuery.trim().isNotEmpty ||
                            _selectedCategoryId != null ||
                            _onlyQuickButtons)
                        ? () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedCategoryId = null;
                              _onlyQuickButtons = false;
                            });
                          }
                        : null,
                  )
                : LayoutBuilder(
                    builder: (context, gridBox) {
                      final cols = gridBox.maxWidth >= 900
                          ? 4
                          : gridBox.maxWidth >= 600
                              ? 3
                              : 2;
                      return GridView.builder(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: AppSpacing.md - 4,
                          mainAxisSpacing: AppSpacing.md - 4,
                          mainAxisExtent: 172,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, i) =>
                            _buildPosProductCard(items[i], quickMap),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPosProductCard(
    Map<String, dynamic> product,
    Map<int, Map<String, dynamic>> quickMap,
  ) {
    final pid = _productIdOf(product);
    final inCartQty = _posCart[pid]?.quantity ?? 0;
    final quickLayout = quickMap[pid];
    final accentColor =
        colors['${quickLayout?['color'] ?? ''}'] ?? AppTheme.primary;
    final imageUrl = Api.resolveMediaUrl(product['image_url']);
    final stock = _availableStockOf(product);
    final isOutOfStock = stock <= 0;

    return Material(
      color: isOutOfStock
          ? AppTheme.surfaceAlt
          : (inCartQty > 0
              ? AppTheme.primarySoft.withValues(alpha: 0.45)
              : AppTheme.surface),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _addToCart(product),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: inCartQty > 0 ? AppTheme.primary : AppTheme.border,
              width: inCartQty > 0 ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            width: 42,
                            height: 42,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _productFallbackAvatar(accentColor),
                          )
                        : _productFallbackAvatar(accentColor),
                  ),
                  const Spacer(),
                  if (inCartQty > 0)
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.pillAll,
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            borderRadius: AppRadius.pillAll,
                            onTap: () => _updateCartQty(pid, -1),
                            child: Padding(
                              padding: const EdgeInsets.all(5),
                              child: Icon(
                                inCartQty == 1
                                    ? Icons.delete_outline_rounded
                                    : Icons.remove_rounded,
                                size: 16,
                                color: inCartQty == 1
                                    ? AppColors.danger
                                    : AppColors.primaryDark,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Text(
                              '$inCartQty',
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: AppRadius.pillAll,
                            onTap: () => _addToCart(product),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: AppRadius.smAll,
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        color: accentColor,
                        size: 20,
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Tooltip(
                message: td(product['product_name']),
                waitDuration: const Duration(milliseconds: 350),
                child: Text(
                  td(product['product_name']),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.2,
                    color: AppTheme.textPrimary,
                    height: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final hhEval = HappyHourHelper.evaluateLocal(
                          happyHours,
                        );
                        final hhApplies = hhEval.active != null &&
                            HappyHourHelper.appliesToProduct(
                              hhEval.active,
                              pid,
                            );
                        final hhPct = !hhApplies
                            ? 0.0
                            : (double.tryParse(
                                    '${hhEval.active!['discount_percent'] ?? 0}',
                                  ) ??
                                  0);
                        final baseP =
                            double.tryParse('${product['price'] ?? 0}') ?? 0;
                        final effP = HappyHourHelper.applyDiscount(
                          baseP,
                          hhPct,
                        );
                        return Wrap(
                          spacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              formatMoney(effP),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                            if (hhPct > 0 && baseP > effP)
                              Text(
                                formatMoney(baseP),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.textMuted,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  Text(
                    '${tr('Lager', 'Stock', 'Kho')}: ${stock.toStringAsFixed(stock.truncateToDouble() == stock ? 0 : 1)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _productFallbackAvatar(Color accent) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(Icons.restaurant_rounded, color: accent, size: 21),
      );

  Widget _buildBillPanel({
    bool isSheet = false,
    ScrollController? scrollController,
  }) {
    final table = _selectedTable;
    final tableId = table == null ? null : _tableIdOf(table);
    final activeOrders = _ordersForTable(tableId);
    final savedTotal = _savedOrdersTotalForTable(tableId);
    final visual = table == null ? null : _tableVisual(table);

    return Container(
      color: AppTheme.surface,
      child: Column(
        children: [
          if (isSheet)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: AppTheme.primaryDark,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        table == null
                            ? tr('Kein Tisch gewählt', 'No Table Selected', 'Chưa chọn bàn')
                            : '${tr('Rechnung', 'Bill', 'Hóa đơn')} • ${td(table['table_name'])}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (visual != null)
                        Text(
                          visual.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: visual.color,
                          ),
                        ),
                    ],
                  ),
                ),
                if (table != null)
                  PopupMenuButton<String>(
                    tooltip: tr('Schnellaktionen Tisch', 'Quick Table Actions', 'Tác vụ bàn nhanh'),
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: (st) => _changeTableStatusQuick(table, st),
                    itemBuilder: (_) => [
                      PopupMenuItem<String>(
                        value: 'AVAILABLE',
                        child: Text(tr('Als Frei markieren', 'Mark Available', 'Đặt về Bàn trống')),
                      ),
                      PopupMenuItem<String>(
                        value: 'OCCUPIED',
                        child: Text(tr('Als Besetzt markieren', 'Mark Occupied', 'Đánh dấu Đang có khách')),
                      ),
                      PopupMenuItem<String>(
                        value: 'RESERVED',
                        child: Text(tr('Als Reserviert markieren', 'Mark Reserved', 'Đánh dấu Đã đặt trước')),
                      ),
                    ],
                  ),
                if (_posCart.isNotEmpty)
                  IconButton(
                    tooltip: 'Xóa món đang chọn thêm',
                    onPressed: () async {
                      final confirmed = await AppConfirmDialog.show(
                        context,
                        title: 'Xóa giỏ tạm tính?',
                        message:
                            'Toàn bộ $_cartTotalQty món chưa lưu tại bàn này sẽ bị xóa khỏi khay tạm tính.',
                        confirmLabel: 'Xóa tất cả',
                        isDanger: true,
                      );
                      if (!confirmed || !mounted) return;
                      setState(() => _posCart.clear());
                      _billRevision.value++;
                    },
                    icon: const Icon(
                      Icons.delete_sweep_outlined,
                      color: AppColors.danger,
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: activeOrders.isEmpty && _posCart.isEmpty
                ? AppEmptyState(
                    icon: Icons.shopping_basket_outlined,
                    title: tr(
                      'Noch keine Speisen an diesem Tisch',
                      'No items ordered at this table yet',
                      'Chưa có món ăn nào tại bàn này',
                    ),
                    subtitle: tr(
                      'Tippen Sie auf ein Gericht in der Speisekarte, um es zur Rechnung hinzuzufügen.',
                      'Tap any dish in the menu to add it directly to this bill.',
                      'Chạm vào món ăn trong thực đơn để thêm nhanh vào hóa đơn tạm tính.',
                    ),
                  )
                : ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(14),
                    children: [
                      if (activeOrders.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                            'ĐƠN ĐANG PHỤC VỤ TẠI BÀN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ),
                        for (final o in activeOrders) _buildActiveOrderCard(o),
                        const SizedBox(height: 12),
                      ],
                      if (_posCart.isNotEmpty) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                            'MÓN GỌI THÊM (CHƯA LƯU)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppTheme.primaryDark,
                            ),
                          ),
                        ),
                        for (final line in _posCart.values)
                          _buildCartLineTile(line),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _orderNoteController,
                          decoration: const InputDecoration(
                            hintText: 'Ghi chú chung cho lần gọi món này...',
                            prefixIcon: Icon(
                              Icons.sticky_note_2_outlined,
                              size: 19,
                            ),
                            isDense: true,
                          ),
                        ),
                      ],
                      if (savedTotal > 0 || _cartSubtotal > 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (savedTotal > 0 && _cartSubtotal > 0) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Đơn đã lưu tại bàn:',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      formatMoney(savedTotal),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Món chọn thêm ($_cartTotalQty):',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      formatMoney(_cartNetSubtotal),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                                if (_cartTaxAmount > 0) ...[
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Thuế VAT (món chọn thêm):',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        '+${formatMoney(_cartTaxAmount)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Divider(height: 1),
                                ),
                              ] else if (savedTotal <= 0 &&
                                  _cartTaxAmount > 0) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Tạm tính ($_cartTotalQty món):',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      formatMoney(_cartNetSubtotal),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Thuế VAT:',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '+${formatMoney(_cartTaxAmount)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Divider(height: 1),
                                ),
                              ],
                              CouponSelectorCard(
                                availableCoupons: coupons,
                                selectedCode: _selectedPosCouponCode,
                                grossAmount: _discountEligibleGross,
                                onSelectCode: (nextCode) {
                                  setState(
                                    () => _selectedPosCouponCode = nextCode,
                                  );
                                  _billRevision.value++;
                                },
                              ),
                              if (_posCouponDiscount > 0) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        tr(
                                          'Gutschein (${_selectedPosCouponCode ?? ''}):',
                                          'Promo code (${_selectedPosCouponCode ?? ''}):',
                                          'Mã giảm giá (${_selectedPosCouponCode ?? ''}):',
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '-${formatMoney(_posCouponDiscount)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: const BoxDecoration(
              color: AppTheme.background,
              border: Border(top: BorderSide(color: AppTheme.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('GESAMTSUMME', 'TOTAL DUE', 'TỔNG THANH TOÁN'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatMoney(_combinedBillTotal),
                          maxLines: 1,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: _submittingPos || _posCart.isEmpty
                              ? null
                              : _saveCurrentOrderToTable,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: Text(
                            tr('Speichern', 'Save', 'Lưu đơn'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: _submittingPos
                              ? null
                              : () => _checkoutAndClearTable(
                                    closeSheet: isSheet,
                                  ),
                          icon: const Icon(Icons.payments_rounded, size: 20),
                          label: Text(
                            tr('Bezahlen', 'Checkout', 'Thanh toán'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderCard(Map<String, dynamic> order) {
    final code = '${order['order_code'] ?? ''}';
    final isCustomer = code.toUpperCase().startsWith('KH-');
    final note = '${order['note'] ?? ''}'.trim();
    final items = _castMapList(order['items']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCustomer
            ? AppTheme.waitingCustomerBg.withValues(alpha: 0.45)
            : AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCustomer
              ? AppTheme.waitingCustomer.withValues(alpha: 0.35)
              : AppTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCustomer
                    ? Icons.person_pin_circle_rounded
                    : Icons.point_of_sale_rounded,
                size: 16,
                color: isCustomer
                    ? AppTheme.waitingCustomer
                    : AppTheme.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  code,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Text(
                formatMoney(order['total_amount']),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: AppTheme.primaryDark,
                ),
              ),
            ],
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Ghi chú: $note',
              style: const TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (items.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Divider(height: 1),
            ),
            for (final it in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Text(
                      '${(double.tryParse('${it['quantity'] ?? 1}') ?? 1).toStringAsFixed(0)}x ',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${it['product_name'] ?? ''}'
                        '${'${it['note'] ?? ''}'.trim().isNotEmpty ? ' (${it['note']})' : ''}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      formatMoney(it['total_price']),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCartLineTile(_PosCartLine line) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${formatMoney(line.price)} × ${line.quantity} = ${formatMoney(line.lineTotal)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ghi chú món',
                visualDensity: VisualDensity.compact,
                onPressed: () => _editCartLineNote(line),
                icon: Icon(
                  Icons.edit_note_rounded,
                  size: 20,
                  color: line.note.isNotEmpty
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
              ),
              _qtyIconBtn(
                line.quantity <= 1
                    ? Icons.delete_outline_rounded
                    : Icons.remove_rounded,
                () => _updateCartQty(line.productId, -1),
                danger: line.quantity <= 1,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '${line.quantity}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              _qtyIconBtn(
                Icons.add_rounded,
                () => _updateCartQty(line.productId, 1),
                filled: true,
              ),
            ],
          ),
          if (line.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Ghi chú: ${line.note}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _qtyIconBtn(
    IconData icon,
    VoidCallback onTap, {
    bool filled = false,
    bool danger = false,
  }) =>
      InkWell(
        borderRadius: AppRadius.smAll,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: filled
                ? AppColors.primary
                : (danger ? AppColors.dangerBg : AppColors.background),
            borderRadius: AppRadius.smAll,
            border: filled
                ? null
                : Border.all(
                    color: danger
                        ? AppColors.danger.withValues(alpha: 0.35)
                        : AppColors.border,
                  ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: filled
                ? Colors.white
                : (danger ? AppColors.danger : AppColors.textPrimary),
          ),
        ),
      );

  Widget _buildRecentOrdersSection() {
    final tableNameById = <int, String>{
      for (final t in tables)
        _tableIdOf(t): '${t['table_name'] ?? 'Bàn #${_tableIdOf(t)}'}',
    };
    final filtered = recentOrders.where((o) {
      if (_historyStatusFilter == 'ALL') return true;
      final st = '${o['status'] ?? ''}'.trim().toUpperCase();
      if (_historyStatusFilter == 'ACTIVE') {
        return st == 'OPEN' ||
            st == 'CONFIRMED' ||
            st == 'PREPARING' ||
            st == 'SERVED';
      }
      return st == _historyStatusFilter;
    }).toList();

    const filters = <MapEntry<String, String>>[
      MapEntry<String, String>('ALL', 'Tất cả'),
      MapEntry<String, String>('ACTIVE', 'Đang phục vụ'),
      MapEntry<String, String>('COMPLETED', 'Hoàn tất'),
      MapEntry<String, String>('CANCELLED', 'Đã hủy'),
    ];

    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm + 2,
              AppSpacing.md,
              AppSpacing.sm + 2,
            ),
            child: AppFilterPicker<String>(
              title: 'Lọc đơn hàng theo trạng thái',
              prefixLabel: 'Trạng thái',
              icon: Icons.receipt_long_rounded,
              scrollableDesktop: true,
              value: _historyStatusFilter,
              options: <AppFilterOption<String>>[
                for (final f in filters)
                  AppFilterOption<String>(value: f.key, label: f.value),
              ],
              onChanged: (String next) =>
                  setState(() => _historyStatusFilter = next),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: load,
              child: filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        AppEmptyState(
                          icon: Icons.receipt_long_rounded,
                          title: 'Chưa có đơn hàng nào',
                          subtitle: _historyStatusFilter == 'ALL'
                              ? 'Các đơn hàng phát sinh sẽ hiển thị tại đây.'
                              : 'Không có đơn hàng nào khớp bộ lọc trạng thái đang chọn.',
                          actionLabel: _historyStatusFilter != 'ALL'
                              ? 'Xem tất cả'
                              : null,
                          secondaryAction: true,
                          onAction: _historyStatusFilter != 'ALL'
                              ? () =>
                                  setState(() => _historyStatusFilter = 'ALL')
                              : null,
                        ),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) {
                        final o = filtered[idx];
                        final code =
                            '${o['order_code'] ?? '#${o['id'] ?? ''}'}'.trim();
                        final tid = int.tryParse('${o['table_id'] ?? ''}');
                        final tableLabel = tid == null
                            ? 'Mang về'
                            : (tableNameById[tid] ?? 'Bàn #$tid');
                        final stStyle = AppColors.orderStatusStyle(
                          '${o['status'] ?? ''}',
                        );
                        final createdRaw = '${o['created_at'] ?? ''}';
                        final parsedTime = DateTime.tryParse(createdRaw);
                        final timeLabel = parsedTime != null
                            ? formatDateTime(parsedTime.toLocal())
                            : createdRaw;

                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.sm + 2,
                          ),
                          child: AppListCard(
                            title: Text(code),
                            subtitle: Text('$tableLabel · $timeLabel'),
                            trailing: Text(
                              formatMoney(o['total'] ?? o['total_amount']),
                              style: AppTextStyles.cardTitle.copyWith(
                                color: AppColors.primaryDark,
                                fontSize: 15,
                              ),
                            ),
                            badges: [
                              AppStatusChip.fromStatus(stStyle, showDot: true),
                            ],
                            onTap: tid == null
                                ? null
                                : () {
                                    setState(() {
                                      _switchSelectedTable(tid);
                                      _compactTab = 0;
                                    });
                                    _billRevision.value++;
                                    _openMobileBillSheet();
                                  },
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactBottomBillBar() {
    final table = _selectedTable;
    final activeCount = _ordersForTable(_selectedTableId).length;
    final summaryParts = <String>[
      if (table == null) 'Chưa chọn bàn' else '${table['table_name']}',
      if (activeCount > 0) '$activeCount đơn mở',
      if (_cartTotalQty > 0) '$_cartTotalQty món mới',
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm + 2,
        AppSpacing.md,
        AppSpacing.sm + 2,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: AppRadius.smAll,
                onTap: _openMobileBillSheet,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      summaryParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      formatMoney(_combinedBillTotal),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            AppPrimaryButton(
              label: 'Xem hóa đơn',
              icon: Icons.receipt_long_rounded,
              minHeight: 46,
              onPressed: _openMobileBillSheet,
            ),
          ],
        ),
      ),
    );
  }

  // ======================= GIAO DIỆN BỐ TRÍ NÚT BÁN =======================

  Widget _buildLayoutEditorBody(double maxWidth) {
    final pageItems = _pageLayouts;
    final cols = maxWidth >= 1100
        ? 4
        : maxWidth >= 720
            ? 3
            : 2;

    return Padding(
      padding: EdgeInsets.all(maxWidth < 600 ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var p = 1; p <= 6; p++)
                    ChoiceChip(
                      label: Text('Trang $p'),
                      selected: page == p,
                      selectedColor: AppTheme.primarySoft,
                      side: BorderSide(
                        color: page == p ? AppTheme.primary : AppTheme.border,
                      ),
                      labelStyle: TextStyle(
                        fontWeight:
                            page == p ? FontWeight.w700 : FontWeight.w600,
                        color: page == p
                            ? AppTheme.primaryDark
                            : AppTheme.textPrimary,
                      ),
                      onSelected: (_) => setState(() => page = p),
                    ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: saving ? null : addProductToLayout,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text('Thêm nút vào Trang $page'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: pageItems.isEmpty
                ? Card(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.grid_view_rounded,
                              size: 48,
                              color: AppTheme.textMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Trang $page chưa có nút bán nhanh nào',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Nhấn "Thêm nút" để gắn các món bán chạy lên màn hình POS cho nhân viên bấm siêu tốc.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 162,
                    ),
                    itemCount: pageItems.length,
                    itemBuilder: (_, index) {
                      final item = pageItems[index];
                      final prod = _findProductById(item['product_id']);
                      final colorKey = '${item['color'] ?? 'orange'}';
                      final tileColor = colors[colorKey] ?? AppTheme.primary;

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: tileColor.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tileColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '#${index + 1}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: tileColor,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                PopupMenuButton<String>(
                                  tooltip: 'Đổi màu nút',
                                  onSelected: (c) => updateLayoutColor(item, c),
                                  itemBuilder: (_) => colors.entries
                                      .map(
                                        (e) => PopupMenuItem<String>(
                                          value: e.key,
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 7,
                                                backgroundColor: e.value,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                colorLabels[e.key] ?? e.key,
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  child: CircleAvatar(
                                    radius: 11,
                                    backgroundColor: tileColor,
                                    child: const Icon(
                                      Icons.palette_outlined,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                IconButton(
                                  tooltip: 'Gỡ nút',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: saving
                                      ? null
                                      : () => removeLayoutItem(item),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppTheme.danger,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              '${prod?['product_name'] ?? 'Món #${item['product_id']}'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    prod != null
                                        ? formatMoney(prod['price'])
                                        : '',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      color: tileColor,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Đẩy sang trái',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(
                                    minWidth: 30,
                                    minHeight: 30,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: saving || index == 0
                                      ? null
                                      : () => moveLayoutItem(index, -1),
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 17,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Đẩy sang phải',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(
                                    minWidth: 30,
                                    minHeight: 30,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: saving ||
                                          index == pageItems.length - 1
                                      ? null
                                      : () => moveLayoutItem(index, 1),
                                  icon: const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 17,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
