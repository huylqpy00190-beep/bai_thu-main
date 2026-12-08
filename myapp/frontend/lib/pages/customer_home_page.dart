import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/category_tree.dart';
import '../core/coupon_helper.dart';
import '../core/customer_session_storage.dart';
import '../core/format.dart';
import '../core/happy_hour_helper.dart';
import '../core/item_note_helper.dart';
import '../widgets/common/app_ui.dart';

class _CartItem {
  Map<String, dynamic> product;
  int quantity;
  String note;

  _CartItem({
    required this.product,
    this.quantity = 1,
  }) : note = '';

  int get productId =>
      int.tryParse('${product['product_id'] ?? product['id'] ?? 0}') ?? 0;
  String get name => '${product['product_name'] ?? ''}';
  double get price => double.tryParse('${product['price'] ?? 0}') ?? 0;
  double get taxPercent =>
      double.tryParse('${product['tax_percent'] ?? 0}') ?? 0;
  double get lineSubtotal => price * quantity;
  double get lineTax => lineSubtotal * taxPercent / 100;
  double get lineTotal => lineSubtotal + lineTax;
}

class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({super.key});

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  Map<String, dynamic> _store = const <String, dynamic>{};
  List<Map<String, dynamic>> _categories = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _products = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _tables = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _areas = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _itemNotes = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _coupons = <Map<String, dynamic>>[];
  Map<String, dynamic>? _activeHappyHour;
  List<Map<String, dynamic>> _todayHappyHours = <Map<String, dynamic>>[];

  int? _selectedCategoryId;
  int? _selectedSubCategoryId;
  int? _selectedTableId;
  String? _selectedCouponCode;
  String _searchQuery = '';

  final Map<int, _CartItem> _cart = <int, _CartItem>{};
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerPhoneController =
      TextEditingController();
  final TextEditingController _orderNoteController = TextEditingController();

  bool _loading = true;
  bool _submittingOrder = false;
  bool _refreshingOrder = false;
  String? _error;

  Map<String, dynamic>? _activeOrder;
  Timer? _orderPollTimer;

  // Đồng bộ tức thì giỏ hàng giữa trang chính và BottomSheet trên điện thoại
  final ValueNotifier<int> _cartRevision = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _initPage();
  }

  @override
  void dispose() {
    _orderPollTimer?.cancel();
    _searchController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _orderNoteController.dispose();
    _cartRevision.dispose();
    super.dispose();
  }

  Future<void> _initPage() async {
    await _loadData();
    await _restoreLastTrackedOrder();
  }

  Future<void> _restoreLastTrackedOrder() async {
    final savedCode = await CustomerSessionStorage.getLastOrderCode();
    if (savedCode.isNotEmpty) {
      await _fetchTrackedOrder(savedCode, silent: true);
    }
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait<Map<String, dynamic>>(
        <Future<Map<String, dynamic>>>[
          Api.getPublicStore(),
          Api.getPublicMenu(),
          Api.getPublicTables(),
        ],
      );
      if (!mounted) return;
      final storeData = results[0];
      final menuData = results[1];
      final tableData = results[2];

      setState(() {
        _store = storeData;
        _categories = ((menuData['categories'] as List?) ?? const <dynamic>[])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _products = ((menuData['products'] as List?) ?? const <dynamic>[])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _itemNotes = ((menuData['item_notes'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _coupons = ((menuData['coupons'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _activeHappyHour = menuData['active_happy_hour'] is Map
            ? Map<String, dynamic>.from(menuData['active_happy_hour'] as Map)
            : null;
        _todayHappyHours =
            ((menuData['today_happy_hours'] as List?) ?? const <dynamic>[])
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
        _areas = ((tableData['areas'] as List?) ?? const <dynamic>[])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _tables = ((tableData['tables'] as List?) ?? const <dynamic>[])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _clearUnavailableSelectedTable();
        _syncCartWithLatestStock();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _refreshTablesOnly() async {
    try {
      final tableData = await Api.getPublicTables();
      if (!mounted) return;
      setState(() {
        _areas = ((tableData['areas'] as List?) ?? const <dynamic>[])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _tables = ((tableData['tables'] as List?) ?? const <dynamic>[])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        _clearUnavailableSelectedTable();
      });
    } catch (_) {}
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    final Set<int>? allowedCategoryIds = _selectedSubCategoryId != null
        ? <int>{_selectedSubCategoryId!}
        : (_selectedCategoryId != null
              ? CategoryTree.matchingCategoryIds(
                  _categories,
                  _selectedCategoryId!,
                )
              : null);
    return _products.where((p) {
      if (allowedCategoryIds != null) {
        final pidCat = int.tryParse('${p['category_id'] ?? ''}');
        final parentCat = int.tryParse('${p['parent_category_id'] ?? ''}');
        final matchedDirect =
            pidCat != null && allowedCategoryIds.contains(pidCat);
        final matchedByParent =
            _selectedSubCategoryId == null &&
            parentCat != null &&
            parentCat == _selectedCategoryId;
        if (!matchedDirect && !matchedByParent) {
          return false;
        }
      }
      if (query.isEmpty) return true;
      final name = '${p['product_name'] ?? ''}'.toLowerCase();
      final desc = '${p['description'] ?? ''}'.toLowerCase();
      final cat = CategoryTree.formatProductCategoryLabel(
        p,
        _categories,
      ).toLowerCase();
      return name.contains(query) || desc.contains(query) || cat.contains(query);
    }).toList();
  }

  Map<String, dynamic>? get _selectedTable {
    if (_selectedTableId == null) return null;
    for (final t in _tables) {
      if (int.tryParse('${t['table_id'] ?? t['id']}') == _selectedTableId) {
        return t;
      }
    }
    return null;
  }

  void _clearUnavailableSelectedTable() {
    if (_selectedTableId == null) return;
    final table = _selectedTable;
    if (table == null ||
        '${table['status'] ?? ''}'.toUpperCase() != 'AVAILABLE') {
      _selectedTableId = null;
    }
  }

  int get _totalCartCount =>
      _cart.values.fold<int>(0, (sum, item) => sum + item.quantity);

  double get _cartSubtotal =>
      _cart.values.fold<double>(0.0, (sum, item) => sum + item.lineSubtotal);

  double get _cartTax =>
      _cart.values.fold<double>(0.0, (sum, item) => sum + item.lineTax);

  double get _cartGross => _cartSubtotal + _cartTax;

  Map<String, dynamic>? get _selectedCoupon =>
      CouponHelper.findByCode(_coupons, _selectedCouponCode);

  double get _cartDiscount =>
      CouponHelper.calculateDiscount(_selectedCoupon, _cartGross);

  String? get _effectiveCouponCode {
    final code = (_selectedCouponCode ?? '').trim();
    if (code.isEmpty) return null;
    final matched = _selectedCoupon;
    if (matched != null &&
        _cartGross + 0.001 < CouponHelper.minOrderOf(matched)) {
      return null;
    }
    return code;
  }

  double get _cartTotal =>
      (_cartGross - _cartDiscount).clamp(0.0, double.infinity);

  void _notifyCartChanged() {
    _cartRevision.value++;
    if (mounted) setState(() {});
  }

  int? _availableStock(Map<String, dynamic> product) {
    if (!product.containsKey('stock_quantity') ||
        product['stock_quantity'] == null) {
      return null;
    }
    final parsed = double.tryParse('${product['stock_quantity']}');
    if (parsed == null) return 0;
    return parsed.floor();
  }

  void _syncCartWithLatestStock() {
    if (_cart.isEmpty) return;
    final latestById = <int, Map<String, dynamic>>{
      for (final p in _products)
        (int.tryParse('${p['product_id'] ?? p['id'] ?? 0}') ?? 0): p,
    };
    final toRemove = <int>[];
    for (final entry in _cart.entries) {
      final latest = latestById[entry.key];
      if (latest == null) continue;
      entry.value.product = latest;
      final stock = _availableStock(latest);
      if (stock != null) {
        if (stock <= 0) {
          toRemove.add(entry.key);
        } else if (entry.value.quantity > stock) {
          entry.value.quantity = stock;
        }
      }
    }
    for (final id in toRemove) {
      _cart.remove(id);
    }
    if (toRemove.isNotEmpty) {
      _cartRevision.value++;
    }
  }

  void _showStockWarning(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.warning,
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
  }

  void _addToCart(Map<String, dynamic> product) {
    final id =
        int.tryParse('${product['product_id'] ?? product['id'] ?? 0}') ?? 0;
    if (id <= 0) return;
    final stock = _availableStock(product);
    final productName = '${product['product_name'] ?? 'Món ăn'}';
    if (stock != null && stock <= 0) {
      _showStockWarning('Món "$productName" hiện đã hết hàng.');
      return;
    }
    final existing = _cart[id];
    if (existing != null) {
      if (stock != null && existing.quantity >= stock) {
        _showStockWarning('Món "$productName" chỉ còn tối đa $stock phần.');
        return;
      }
      existing.quantity += 1;
    } else {
      _cart[id] = _CartItem(product: product, quantity: 1);
    }
    _notifyCartChanged();
  }

  void _changeCartQty(int productId, int delta) {
    final item = _cart[productId];
    if (item == null) return;
    final next = item.quantity + delta;
    if (delta > 0) {
      final latestProduct = _products.cast<Map<String, dynamic>?>().firstWhere(
            (p) =>
                p != null &&
                (int.tryParse('${p['product_id'] ?? p['id'] ?? 0}') ?? 0) ==
                    productId,
            orElse: () => item.product,
          )!;
      final stock = _availableStock(latestProduct);
      if (stock != null && stock <= 0) {
        _cart.remove(productId);
        _notifyCartChanged();
        _showStockWarning('Món "${item.name}" vừa hết hàng.');
        return;
      }
      if (stock != null && next > stock) {
        _showStockWarning('Món "${item.name}" chỉ còn tối đa $stock phần.');
        return;
      }
    }
    if (next <= 0) {
      _cart.remove(productId);
    } else if (next <= 999) {
      item.quantity = next;
    }
    _notifyCartChanged();
  }

  Future<void> _editCartItemNote(_CartItem item) async {
    final suggestions = ItemNoteHelper.suggestionsForProduct(
      product: item.product,
      allItemNotes: _itemNotes,
      categories: _categories,
    );

    final saved = await showSmartItemNoteDialog(
      context,
      itemName: item.name,
      initialNote: item.note,
      suggestions: suggestions,
    );
    if (saved != null) {
      item.note = saved;
      _notifyCartChanged();
    }
  }

  Future<int?> _openTablePickerDialog() async {
    await _refreshTablesOnly();
    if (!mounted) return null;

    final chosen = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        final areaNames = <int, String>{
          for (final a in _areas)
            if (int.tryParse('${a['area_id'] ?? a['id']}') != null)
              int.parse('${a['area_id'] ?? a['id']}'): '${a['area_name'] ?? ''}',
        };
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 560),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Chọn bàn đang ngồi',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Chỉ chọn được các bàn đang trống để gọi món.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: <Widget>[
                      _legendChip(
                        'Bàn trống',
                        AppTheme.tableAvailable,
                        AppTheme.tableAvailableBg,
                      ),
                      _legendChip(
                        'Đang có khách',
                        AppTheme.tableOccupied,
                        AppTheme.tableOccupiedBg,
                      ),
                      _legendChip(
                        'Đã đặt trước',
                        AppTheme.tableReserved,
                        AppTheme.tableReservedBg,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: _tables.isEmpty
                        ? const Center(
                            child: Text(
                              'Quán chưa thiết lập danh sách bàn.',
                              style: TextStyle(color: AppTheme.textMuted),
                            ),
                          )
                        : GridView.builder(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 175,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 124,
                            ),
                            itemCount: _tables.length,
                            itemBuilder: (_, index) {
                              final table = _tables[index];
                              final id = int.tryParse(
                                    '${table['table_id'] ?? table['id']}',
                                  ) ??
                                  0;
                              final status =
                                  '${table['status'] ?? ''}'.toUpperCase();
                              final selectable = status == 'AVAILABLE';
                              final isSelected =
                                  selectable && id == _selectedTableId;
                              final style = AppTheme.tableStatusStyle(status);
                              final areaId = int.tryParse('${table['area_id']}');
                              final areaLabel =
                                  '${table['area_name'] ?? ''}'.trim().isNotEmpty
                                      ? '${table['area_name']}'
                                      : (areaNames[areaId] ?? '');

                              return InkWell(
                                onTap: selectable
                                    ? () => Navigator.of(dialogContext).pop(id)
                                    : null,
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primarySoft
                                        : selectable
                                            ? AppTheme.surface
                                            : AppTheme.surfaceAlt,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primary
                                          : style.color.withValues(alpha: 0.45),
                                      width: isSelected ? 2 : 1.1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: <Widget>[
                                          Expanded(
                                            child: Text(
                                              'Bàn ${table['table_name'] ?? ''}',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5,
                                                color: selectable
                                                    ? AppTheme.textPrimary
                                                    : AppColors.textMuted,
                                              ),
                                            ),
                                          ),
                                          if (isSelected)
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              color: AppTheme.primary,
                                              size: 18,
                                            ),
                                        ],
                                      ),
                                      Text(
                                        areaLabel.isEmpty
                                            ? '${table['capacity'] ?? 4} ghế'
                                            : '$areaLabel • ${table['capacity'] ?? 4} ghế',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: style.background,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          style.label,
                                          style: TextStyle(
                                            color: style.color,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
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
          ),
        );
      },
    );

    if (chosen != null && mounted) {
      setState(() => _selectedTableId = chosen);
      _cartRevision.value++;
    }
    return chosen;
  }

  Widget _legendChip(String label, Color color, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );

  Future<void> _submitOrder({bool closeSheetOnSuccess = false}) async {
    if (_submittingOrder) return;
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn ít nhất 1 món trước khi gửi đơn.'),
        ),
      );
      return;
    }

    var tableId = _selectedTableId;
    final currentTable = _selectedTable;
    if (tableId != null &&
        (currentTable == null ||
            '${currentTable['status'] ?? ''}'.toUpperCase() != 'AVAILABLE')) {
      setState(() => _selectedTableId = null);
      tableId = null;
    }
    if (tableId == null) {
      tableId = await _openTablePickerDialog();
      if (tableId == null || !mounted) return;
    }

    final phone = _customerPhoneController.text.trim();
    if (phone.isNotEmpty &&
        !RegExp(r'^\+?[0-9() .-]{8,20}$').hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.danger,
          content: Text('Số điện thoại chưa đúng định dạng (8–15 chữ số).'),
        ),
      );
      return;
    }

    setState(() => _submittingOrder = true);
    _cartRevision.value++;
    try {
      final itemsPayload = _cart.values
          .map(
            (item) => <String, dynamic>{
              'product_id': item.productId,
              'quantity': item.quantity,
              if (item.note.trim().isNotEmpty) 'note': item.note.trim(),
            },
          )
          .toList();

      final clientToken =
          await CustomerSessionStorage.getOrCreateClientToken();
      final response = await Api.createPublicOrder(
        tableId: tableId,
        items: itemsPayload,
        orderType: 'DINE_IN',
        customerName: _customerNameController.text.trim(),
        customerPhone: phone,
        note: _orderNoteController.text.trim(),
        clientToken: clientToken,
        couponCode: _effectiveCouponCode,
      );

      if (!mounted) return;
      final serverToken = '${response['client_token'] ?? ''}'.trim();
      if (serverToken.isNotEmpty) {
        await CustomerSessionStorage.setClientToken(serverToken);
      }

      Map<String, dynamic>? order;
      if (response['order'] is Map) {
        order = Map<String, dynamic>.from(response['order'] as Map);
      }

      _cart.clear();
      _selectedCouponCode = null;
      _orderNoteController.clear();

      final code =
          '${order?['order_code'] ?? response['order_code'] ?? response['id'] ?? ''}'
              .trim();
      if (code.isNotEmpty) {
        await CustomerSessionStorage.setLastOrderCode(code);
        if (order != null) {
          _setTrackedOrder(order);
        } else {
          await _fetchTrackedOrder(code, silent: true);
        }
      }

      await _refreshTablesOnly();
      if (!mounted) return;

      if (closeSheetOnSuccess && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.success,
          content: Text(
            '${response['message'] ?? 'Đã gửi yêu cầu gọi món thành công!'}',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.danger,
            content: Text('$e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submittingOrder = false);
        _cartRevision.value++;
      }
    }
  }

  void _setTrackedOrder(Map<String, dynamic> order) {
    setState(() => _activeOrder = order);
    _orderPollTimer?.cancel();

    final status = '${order['status'] ?? ''}'.toUpperCase();
    final isFinal = status == 'COMPLETED' || status == 'CANCELLED';
    if (!isFinal) {
      final code = '${order['order_code'] ?? order['order_id'] ?? ''}'.trim();
      if (code.isNotEmpty) {
        _orderPollTimer = Timer.periodic(
          const Duration(seconds: 6),
          (_) => _fetchTrackedOrder(code, silent: true),
        );
      }
    }
  }

  Future<void> _fetchTrackedOrder(String code, {bool silent = false}) async {
    if (_refreshingOrder) return;
    if (!silent && mounted) setState(() => _refreshingOrder = true);
    try {
      final clientToken =
          await CustomerSessionStorage.getOrCreateClientToken();
      final order = await Api.getPublicOrder(code, clientToken: clientToken);
      if (!mounted) return;
      _setTrackedOrder(order);
    } catch (e) {
      final msg = '$e';
      if (silent &&
          (msg.contains('Không tìm thấy đơn hàng') ||
              msg.contains('khách hàng khác') ||
              msg.contains('thiết bị'))) {
        await _dismissTrackedOrder();
        return;
      }
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppTheme.danger, content: Text(msg)),
        );
      }
    } finally {
      if (mounted && !silent) setState(() => _refreshingOrder = false);
    }
  }

  Future<void> _dismissTrackedOrder() async {
    _orderPollTimer?.cancel();
    await CustomerSessionStorage.clearLastOrderCode();
    if (mounted) setState(() => _activeOrder = null);
  }

  Future<void> _openOrderLookupDialog() async {
    final ownedCodes = await CustomerSessionStorage.getOwnedOrderCodes();
    if (!mounted) return;
    final code = await showDialog<String>(
      context: context,
      builder: (_) => _OrderLookupDialog(ownedCodes: ownedCodes),
    );
    if (code != null && code.isNotEmpty) {
      final previousOrder = _activeOrder;
      await _fetchTrackedOrder(code);
      if (_activeOrder != null && !identical(_activeOrder, previousOrder)) {
        await CustomerSessionStorage.setLastOrderCode(
          '${_activeOrder!['order_code'] ?? code}',
        );
      }
    }
  }

  void _openMobileCartSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.86,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, scrollController) => ValueListenableBuilder<int>(
            valueListenable: _cartRevision,
            builder: (_, _, _) => _buildCartPanelContent(
              isBottomSheet: true,
              scrollController: scrollController,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(bool compact) {
    final storeName = (_store['store_name'] ?? '').toString().trim();
    final resolvedStoreName =
        storeName.isEmpty ? 'Thực đơn Khách hàng' : storeName;
    final table = _selectedTable;
    final tableLabel =
        table == null ? 'Chọn bàn' : 'Bàn ${table['table_name']}';

    final tableButton = OutlinedButton.icon(
      onPressed: _openTablePickerDialog,
      style: OutlinedButton.styleFrom(
        backgroundColor:
            table != null ? AppColors.primary : AppColors.surfaceInput,
        foregroundColor:
            table != null ? Colors.white : AppColors.textPrimary,
        side: BorderSide(
          color: table != null ? AppColors.primary : AppColors.borderStrong,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 13 : 16,
          vertical: 10,
        ),
        minimumSize: Size(0, compact ? 44 : 42),
      ),
      icon: const Icon(Icons.table_restaurant_rounded, size: 18),
      label: Text(
        tableLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    final searchField = TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: AppTheme.searchDecoration(
        hintText: compact
            ? 'Tìm món ăn, đồ uống...'
            : 'Tìm nhanh tên món ăn, đồ uống...',
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Xóa tìm kiếm',
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
      ),
    );

    if (compact) {
      return Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.border)),
          boxShadow: AppShadows.sm,
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: 'Quay về Cổng chào',
                  onPressed: () => context.go('/'),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceInput,
                    foregroundColor: AppColors.navyDark,
                    minimumSize: const Size(38, 38),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        resolvedStoreName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.25,
                        ),
                      ),
                      Row(
                        children: <Widget>[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Expanded(
                            child: Text(
                              'Thực đơn gọi món tại bàn',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tra cứu mã đơn',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceInput,
                    foregroundColor: AppColors.primaryDark,
                  ),
                  onPressed: _openOrderLookupDialog,
                  icon: const Icon(Icons.receipt_long_rounded, size: 20),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Tải lại thực đơn',
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surfaceInput,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  onPressed: _loading ? null : _loadData,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(child: searchField),
                const SizedBox(width: 8),
                tableButton,
              ],
            ),
          ],
        ),
      );
    }

    final homeButton = TextButton.icon(
      onPressed: () => context.go('/'),
      style: TextButton.styleFrom(
        backgroundColor: AppColors.surfaceInput,
        foregroundColor: AppColors.navyDark,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      ),
      icon: const Icon(Icons.arrow_back_rounded, size: 17),
      label: const Text('Trang chủ'),
    );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.sm,
      ),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
      child: Row(
        children: <Widget>[
          homeButton,
          const SizedBox(width: 12),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              resolvedStoreName,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: (MediaQuery.sizeOf(context).width * 0.23).clamp(170.0, 285.0),
            child: searchField,
          ),
          const SizedBox(width: 10),
          tableButton,
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Tra cứu mã đơn',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surfaceInput,
              foregroundColor: AppColors.primaryDark,
            ),
            onPressed: _openOrderLookupDialog,
            icon: const Icon(Icons.receipt_long_rounded, size: 20),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Tải lại thực đơn',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surfaceInput,
              foregroundColor: AppColors.textPrimary,
            ),
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveOrderTracker() {
    final order = _activeOrder;
    if (order == null) return const SizedBox.shrink();

    final items = (order['items'] as List?) ?? const <dynamic>[];
    final code = '${order['order_code'] ?? order['order_id'] ?? ''}';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            AppColors.surface,
            AppColors.primarySoft.withValues(alpha: 0.45),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.30),
          width: 1.2,
        ),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.primaryDark,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mã đơn: $code',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Đóng',
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: _dismissTrackedOrder,
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          if (items.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (final it in items)
                  if (it is Map)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.pillAll,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '${it['product_name'] ?? ''} x${num.tryParse('${it['quantity']}')?.toStringAsFixed(0) ?? it['quantity']}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'Tổng đơn: ${formatMoney(order['total_amount'])}',
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
              if ((double.tryParse('${order['discount_amount'] ?? 0}') ?? 0) >
                  0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    'Đã giảm ${formatMoney(order['discount_amount'])}',
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductImage(
    Map<String, dynamic> product, {
    double height = 118,
  }) {
    final imageUrl = Api.resolveMediaUrl(product['image_url']);
    final foodType = '${product['food_type'] ?? 'FOOD'}'.toUpperCase();
    final stock = _availableStock(product);
    final outOfStock = stock != null && stock <= 0;
    final lowStock = stock != null && stock > 0 && stock <= 5;
    final hhPct = double.tryParse('${product['happy_hour_percent'] ?? 0}') ?? 0;
    final placeholderIcon = switch (foodType) {
      'DRINK' => Icons.local_cafe_rounded,
      'OTHER' => Icons.bakery_dining_rounded,
      _ => Icons.restaurant_rounded,
    };

    Widget placeholder() => Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[AppTheme.primarySoft, AppTheme.surfaceAlt],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            placeholderIcon,
            size: height > 150 ? 54 : 40,
            color: AppTheme.primary.withValues(alpha: 0.78),
          ),
        );

    final Widget baseImage = imageUrl.isEmpty
        ? placeholder()
        : ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: double.infinity,
              height: height,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder(),
              ),
            ),
          );

    return Stack(
      children: <Widget>[
        Opacity(
          opacity: outOfStock ? 0.48 : 1.0,
          child: baseImage,
        ),
        if (!outOfStock && hhPct > 0)
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: AppRadius.pillAll,
              ),
              child: Text(
                '-${HappyHourHelper.formatPercent(hhPct)}% Giờ vàng',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        if (outOfStock)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: AppRadius.pillAll,
              ),
              child: const Text(
                'Hết hàng',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          )
        else if (lowStock)
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warning,
                borderRadius: AppRadius.pillAll,
              ),
              child: Text(
                'Còn $stock',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _openProductDetailDialog(Map<String, dynamic> product) {
    final stock = _availableStock(product);
    final outOfStock = stock != null && stock <= 0;
    final desc = '${product['description'] ?? ''}'.trim();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Stack(
                  children: <Widget>[
                    _buildProductImage(product, height: 210),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${product['category_name'] ?? ''}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product['product_name'] ?? ''}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (desc.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    desc,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13.5,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      formatMoney(product['price']),
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: outOfStock
                            ? null
                            : () {
                                _addToCart(product);
                                Navigator.of(dialogCtx).pop();
                              },
                        icon: Icon(
                          outOfStock ? Icons.block_rounded : Icons.add_rounded,
                          size: 18,
                        ),
                        label: Text(
                          outOfStock ? 'Hết hàng' : 'Thêm vào giỏ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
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

  Widget _buildProductCard(Map<String, dynamic> product) {
    final id =
        int.tryParse('${product['product_id'] ?? product['id'] ?? 0}') ?? 0;
    final inCartQty = _cart[id]?.quantity ?? 0;
    final description = '${product['description'] ?? ''}'.trim();
    final stock = _availableStock(product);
    final outOfStock = stock != null && stock <= 0;
    final reachedMax = stock != null && inCartQty >= stock;

    return Container(
      decoration: BoxDecoration(
        color: outOfStock
            ? AppColors.surface.withValues(alpha: 0.88)
            : AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: inCartQty > 0
              ? AppColors.primary.withValues(alpha: 0.65)
              : AppColors.border.withValues(alpha: 0.85),
          width: inCartQty > 0 ? 1.5 : 1,
        ),
        boxShadow: AppShadows.sm,
      ),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GestureDetector(
              onTap: () => _openProductDetailDialog(product),
              child: _buildProductImage(product, height: 120),
            ),
            const SizedBox(height: 10),
            Text(
              CategoryTree.formatProductCategoryLabel(product, _categories),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: outOfStock ? AppColors.textMuted : AppColors.primaryDark,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${product['product_name'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: outOfStock
                    ? AppColors.textSecondary
                    : AppTheme.textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
            if (description.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
            const Spacer(),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final hhPct =
                          double.tryParse(
                            '${product['happy_hour_percent'] ?? 0}',
                          ) ??
                          0;
                      final origPrice =
                          double.tryParse(
                            '${product['original_price'] ?? 0}',
                          ) ??
                          0;
                      final curPrice =
                          double.tryParse('${product['price'] ?? 0}') ?? 0;
                      return Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            formatMoney(product['price']),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: outOfStock
                                  ? AppColors.textMuted
                                  : AppTheme.primaryDark,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (hhPct > 0 && origPrice > curPrice)
                            Text(
                              formatMoney(origPrice),
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                if (stock != null && stock > 5)
                  Text(
                    'Còn $stock',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (outOfStock)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    disabledBackgroundColor: AppColors.surfaceAlt,
                    disabledForegroundColor: AppColors.textMuted,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(Icons.block_rounded, size: 17),
                  label: const Text(
                    'Hết hàng',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else if (inCartQty == 0)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: () => _addToCart(product),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 44),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: const Text(
                    'Thêm',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 42,
                      ),
                      onPressed: () => _changeCartQty(id, -1),
                      icon: const Icon(
                        Icons.remove_rounded,
                        size: 20,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    Text(
                      '$inCartQty',
                      style: const TextStyle(
                        color: AppTheme.primaryDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 42,
                        minHeight: 42,
                      ),
                      onPressed: reachedMax
                          ? null
                          : () => _changeCartQty(id, 1),
                      icon: Icon(
                        Icons.add_rounded,
                        size: 20,
                        color: reachedMax
                            ? AppColors.textMuted
                            : AppTheme.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuScrollArea(bool hasRightCart) {
    final products = _filteredProducts;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 920
            ? 4
            : width >= 620
                ? 3
                : 2;

        return CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildActiveOrderTracker(),
                    HappyHourBanner(
                      activeHappyHour: _activeHappyHour,
                      todayHappyHours: _todayHappyHours,
                    ),
                  ],
                ),
              ),
            ),
            Builder(
              builder: (_) {
                final rootCats = CategoryTree.rootCategories(_categories);
                final subCats = _selectedCategoryId == null
                    ? const <Map<String, dynamic>>[]
                    : CategoryTree.childrenOf(
                        _categories,
                        _selectedCategoryId!,
                      );
                final selectedRoot = _selectedCategoryId == null
                    ? null
                    : rootCats
                          .where(
                            (c) => CategoryTree.idOf(c) == _selectedCategoryId,
                          )
                          .firstOrNull;
                final selectedRootName = selectedRoot == null
                    ? ''
                    : CategoryTree.nameOf(selectedRoot);

                return SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyCategoryHeaderDelegate(
                    extent: subCats.isNotEmpty ? 112 : 66,
                    child: Container(
                      color: AppColors.background,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          AppFilterPicker<int?>(
                            title: 'Chọn danh mục thực đơn',
                            prefixLabel: 'Danh mục',
                            icon: Icons.restaurant_menu_rounded,
                            scrollableDesktop: true,
                            value: _selectedCategoryId,
                            options: <AppFilterOption<int?>>[
                              AppFilterOption<int?>(
                                value: null,
                                label: 'Tất cả (${_products.length})',
                              ),
                              for (final cat in rootCats)
                                AppFilterOption<int?>(
                                  value: CategoryTree.idOf(cat),
                                  label: CategoryTree.nameOf(cat),
                                ),
                            ],
                            onChanged: (int? next) => setState(() {
                              _selectedCategoryId = next;
                              _selectedSubCategoryId = null;
                            }),
                          ),
                          if (subCats.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 34,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: <Widget>[
                                  ChoiceChip(
                                    label: Text(
                                      selectedRootName.isEmpty
                                          ? 'Tất cả nhóm con'
                                          : 'Tất cả $selectedRootName',
                                    ),
                                    selected: _selectedSubCategoryId == null,
                                    visualDensity: VisualDensity.compact,
                                    onSelected: (_) => setState(
                                      () => _selectedSubCategoryId = null,
                                    ),
                                  ),
                                  for (final sub in subCats) ...<Widget>[
                                    const SizedBox(width: 8),
                                    ChoiceChip(
                                      label: Text(CategoryTree.nameOf(sub)),
                                      selected:
                                          _selectedSubCategoryId ==
                                          CategoryTree.idOf(sub),
                                      visualDensity: VisualDensity.compact,
                                      onSelected: (_) => setState(
                                        () => _selectedSubCategoryId =
                                            CategoryTree.idOf(sub),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            if (products.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: <Widget>[
                          const Icon(
                            Icons.no_food_rounded,
                            size: 44,
                            color: AppTheme.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.trim().isNotEmpty
                                ? 'Không tìm thấy món phù hợp với "${_searchQuery.trim()}".'
                                : 'Hiện chưa có món ăn nào đang mở bán trong danh mục này.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  !hasRightCart && _totalCartCount > 0 ? 96 : 24,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: 314,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, index) => _buildProductCard(products[index]),
                    childCount: products.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCartPanelContent({
    required bool isBottomSheet,
    ScrollController? scrollController,
  }) {
    final table = _selectedTable;
    final items = _cart.values.toList();

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 12),
          child: Row(
            children: <Widget>[
              const Icon(Icons.shopping_bag_outlined, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Giỏ hàng ($_totalCartCount)',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (items.isNotEmpty)
                TextButton(
                  onPressed: () {
                    _cart.clear();
                    _notifyCartChanged();
                  },
                  child: const Text('Xóa hết'),
                ),
              if (isBottomSheet)
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              InkWell(
                onTap: _openTablePickerDialog,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        table != null ? AppTheme.primarySoft : AppTheme.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: table != null ? AppTheme.primary : AppTheme.border,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.table_restaurant_rounded,
                        color: table != null
                            ? AppTheme.primaryDark
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          table != null
                              ? 'Đang ngồi: Bàn ${table['table_name']}'
                              : 'Chạm để chọn số bàn đang ngồi *',
                          style: TextStyle(
                            color: table != null
                                ? AppTheme.primaryDark
                                : AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.restaurant_menu_rounded,
                        size: 42,
                        color: AppTheme.textMuted,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Giỏ hàng đang trống.\nChạm "Thêm" ở thực đơn để chọn món.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final item in items)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${formatMoney(item.price)} x ${item.quantity} = ${formatMoney(item.lineSubtotal)}',
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Ghi chú riêng cho món',
                              onPressed: () => _editCartItemNote(item),
                              icon: Icon(
                                Icons.edit_note_rounded,
                                size: 20,
                                color: item.note.isNotEmpty
                                    ? AppTheme.primary
                                    : AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                        if (item.note.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            'Ghi chú: ${item.note}',
                            style: const TextStyle(
                              color: AppTheme.primaryDark,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            _qtyButton(
                              Icons.remove_rounded,
                              () => _changeCartQty(item.productId, -1),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            Builder(
                              builder: (_) {
                                final stock = _availableStock(item.product);
                                final reachedMax =
                                    stock != null && item.quantity >= stock;
                                return _qtyButton(
                                  Icons.add_rounded,
                                  reachedMax
                                      ? null
                                      : () => _changeCartQty(item.productId, 1),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 8),
              CouponSelectorCard(
                availableCoupons: _coupons,
                selectedCode: _selectedCouponCode,
                grossAmount: _cartGross,
                onSelectCode: (nextCode) {
                  _selectedCouponCode = nextCode;
                  _notifyCartChanged();
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _customerNameController,
                decoration: const InputDecoration(
                  labelText: 'Tên khách hàng (tùy chọn)',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _customerPhoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại (tùy chọn)',
                  prefixIcon: Icon(Icons.phone_outlined, size: 19),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _orderNoteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú cho bếp / thu ngân',
                  hintText: 'Ví dụ: Lên món cùng lúc, ít cay...',
                  prefixIcon: Icon(Icons.sticky_note_2_outlined, size: 19),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            border: Border(top: BorderSide(color: AppTheme.border)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: <Widget>[
                if (_cartTax > 0 || _cartDiscount > 0) ...<Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Tạm tính',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(formatMoney(_cartSubtotal)),
                    ],
                  ),
                  if (_cartTax > 0) ...<Widget>[
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'Thuế VAT',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(formatMoney(_cartTax)),
                      ],
                    ),
                  ],
                  if (_cartDiscount > 0) ...<Widget>[
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Mã giảm giá (${_selectedCouponCode ?? ''})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '-${formatMoney(_cartDiscount)}',
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                ],
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text(
                        'Tổng cộng',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatMoney(_cartTotal),
                      style: const TextStyle(
                        color: AppTheme.primaryDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: (_cart.isEmpty || _submittingOrder)
                        ? null
                        : () => _submitOrder(closeSheetOnSuccess: isBottomSheet),
                    icon: _submittingOrder
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(
                      _submittingOrder
                          ? 'Đang gửi đơn...'
                          : 'Gửi yêu cầu gọi món',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback? onPressed) => InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: onPressed == null ? AppColors.surfaceAlt : AppTheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: Icon(
            icon,
            size: 20,
            color: onPressed == null ? AppColors.textMuted : AppTheme.textPrimary,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 760;
            final showRightCart = constraints.maxWidth >= 980;

            return Stack(
              children: <Widget>[
                Column(
                  children: <Widget>[
                    _buildTopBar(compact),
                    Expanded(
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _error != null
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 420),
                                      child: Card(
                                        child: Padding(
                                          padding: const EdgeInsets.all(24),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              const Icon(
                                                Icons.wifi_off_rounded,
                                                size: 40,
                                                color: AppTheme.danger,
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                _error!,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: AppTheme.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              ElevatedButton(
                                                onPressed: _loadData,
                                                child: const Text('Thử lại'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: _buildMenuScrollArea(showRightCart),
                                    ),
                                    if (showRightCart)
                                      Container(
                                        width: 392,
                                        margin: const EdgeInsets.fromLTRB(
                                          4,
                                          14,
                                          18,
                                          18,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: AppRadius.xlAll,
                                          border: Border.all(
                                            color: AppColors.border,
                                          ),
                                          boxShadow: AppShadows.md,
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: _buildCartPanelContent(
                                          isBottomSheet: false,
                                        ),
                                      ),
                                  ],
                                ),
                    ),
                  ],
                ),
                if (!showRightCart &&
                    !_loading &&
                    _error == null &&
                    _totalCartCount > 0)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Material(
                      elevation: 8,
                      shadowColor: const Color(0x45111C38),
                      borderRadius: AppRadius.lgAll,
                      color: AppColors.navyDark,
                      child: InkWell(
                        onTap: _openMobileCartSheet,
                        borderRadius: AppRadius.lgAll,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$_totalCartCount món',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  formatMoney(_cartTotal),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Flexible(
                                flex: 0,
                                child: Text(
                                  'Giỏ hàng',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.keyboard_arrow_up_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StickyCategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double extent;

  _StickyCategoryHeaderDelegate({required this.child, this.extent = 58});

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: AppTheme.background,
      elevation: overlapsContent ? 1.5 : 0,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyCategoryHeaderDelegate oldDelegate) =>
      true;
}

class _OrderLookupDialog extends StatefulWidget {
  final List<String> ownedCodes;
  const _OrderLookupDialog({this.ownedCodes = const <String>[]});

  @override
  State<_OrderLookupDialog> createState() => _OrderLookupDialogState();
}

class _OrderLookupDialogState extends State<_OrderLookupDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Đơn của bạn trên máy này'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Để bảo mật riêng tư, mỗi mã đơn chỉ xem được trên đúng thiết bị / cửa sổ đã đặt đơn đó.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (widget.ownedCodes.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                const Text(
                  'Chạm để mở lại đơn vừa đặt:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final String code in widget.ownedCodes)
                      ActionChip(
                        avatar: const Icon(Icons.receipt_rounded, size: 16),
                        label: Text(
                          code,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          Navigator.of(context).pop(code);
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                autofocus: widget.ownedCodes.isEmpty,
                decoration: const InputDecoration(
                  labelText: 'Mã đơn hàng của bạn',
                  hintText: 'Ví dụ: KH-5823',
                  prefixIcon: Icon(Icons.receipt_long_rounded),
                ),
                onSubmitted: (val) {
                  FocusScope.of(context).unfocus();
                  Navigator.of(context).pop(val.trim());
                },
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop();
          },
          child: const Text('Đóng'),
        ),
        ElevatedButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            Navigator.of(context).pop(_controller.text.trim());
          },
          child: const Text('Xem đơn'),
        ),
      ],
    );
  }
}
