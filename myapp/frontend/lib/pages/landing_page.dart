import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';
import '../core/format.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  static const String _heroFoodImageUrl =
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1200&q=80';
  static const String _coffeeFoodImageUrl =
      'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=700&q=80';

  Map<String, dynamic> _store = const <String, dynamic>{};
  List<Map<String, dynamic>> _products = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _categories = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _tables = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _areas = const <Map<String, dynamic>>[];

  bool _loadingStore = true;
  String? _storeError;

  bool _loggedIn = false;
  String _staffName = '';
  String _staffRole = '';
  bool _openingStaff = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait<void>(<Future<void>>[
      _loadStore(),
      _loadLiveShowcase(),
      _loadStaffSession(),
    ]);
  }

  Future<void> _loadStore() async {
    if (mounted) {
      setState(() {
        _loadingStore = true;
        _storeError = null;
      });
    }
    try {
      final data = await Api.getPublicStore();
      if (mounted) {
        setState(() {
          _store = data;
          _loadingStore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _storeError = '$e';
          _loadingStore = false;
        });
      }
    }
  }

  Future<void> _loadLiveShowcase() async {
    try {
      final results = await Future.wait<Map<String, dynamic>>(
        <Future<Map<String, dynamic>>>[
          Api.getPublicMenu(),
          Api.getPublicTables(),
        ],
      );
      if (!mounted) return;
      final menuData = results[0];
      final tableData = results[1];
      setState(() {
        _products = ((menuData['products'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _categories = ((menuData['categories'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _tables = ((tableData['tables'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _areas = ((tableData['areas'] as List?) ?? const <dynamic>[])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      });
    } catch (_) {
      // Giữ bộ thẻ giới thiệu mặc định nếu API phụ chưa sẵn sàng
    }
  }

  Future<void> _loadStaffSession() async {
    final loggedIn = await AuthStore.isLoggedIn();
    final name = (await AuthStore.name() ?? '').trim();
    final role = (await AuthStore.role() ?? '').trim();
    if (mounted) {
      setState(() {
        _loggedIn = loggedIn;
        _staffName = name;
        _staffRole = role;
      });
    }
  }

  Future<void> _openStaffPortal() async {
    if (_openingStaff) return;
    setState(() => _openingStaff = true);
    try {
      final loggedIn = await AuthStore.isLoggedIn();
      if (!mounted) return;
      if (loggedIn) {
        final route = await AuthStore.landingRouteForStaff();
        if (mounted) context.go(route);
      } else {
        context.go('/login');
      }
    } finally {
      if (mounted) setState(() => _openingStaff = false);
    }
  }

  String get _storeName {
    final raw = (_store['store_name'] ?? '').toString().trim();
    return raw.isEmpty ? 'Restaurant POS' : raw;
  }

  String get _storeAddress => (_store['address'] ?? '').toString().trim();

  String get _hotline {
    final hotline =
        (_store['hotline'] ?? _store['phone'] ?? '').toString().trim();
    return hotline.isEmpty ? 'Liên hệ tại quầy' : hotline;
  }

  bool get _isOpen {
    final cfg = _store['display_config'];
    if (cfg is Map && cfg.containsKey('is_open')) {
      return cfg['is_open'] != false;
    }
    return true;
  }

  int get _availableTablesCount => _tables
      .where((t) => '${t['status'] ?? ''}'.toUpperCase() == 'AVAILABLE')
      .length;

  int get _inStockProductsCount => _products.where((p) {
        if (p['stock_quantity'] == null) return true;
        final qty = double.tryParse('${p['stock_quantity']}') ?? 0;
        return qty > 0;
      }).length;

  String get _footerNote {
    final note = (_store['receipt_footer'] ?? '').toString().trim();
    return note.isEmpty
        ? 'Trải nghiệm gọi món hiện đại • Quản lý bán hàng POS tinh gọn'
        : note;
  }

  List<Map<String, String>> get _featuredDishes {
    final cards = <Map<String, String>>[];
    for (final p in _products) {
      if (cards.length >= 4) break;
      final name = '${p['product_name'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      if (p['stock_quantity'] != null) {
        final stock = double.tryParse('${p['stock_quantity']}') ?? 0;
        if (stock <= 0) continue;
      }
      final cat = '${p['category_name'] ?? 'Thực đơn quán'}'.trim();
      final desc = '${p['description'] ?? ''}'.trim();
      final img = Api.resolveMediaUrl(p['image_url']);
      cards.add(<String, String>{
        'name': name,
        'category': cat.isEmpty ? 'Món tại quán' : cat,
        'description': desc,
        'price': formatMoney(p['price']),
        'image': img,
      });
    }
    return cards;
  }

  Widget _buildNavbar(bool compact, {bool isPhone = false}) {
    final statusColor = _isOpen ? AppColors.success : AppColors.warning;
    final statusBg = _isOpen ? AppColors.successBg : AppColors.warningBg;

    if (isPhone) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.sm,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppShadows.primaryGlow,
              ),
              child: const Icon(
                Icons.restaurant_menu_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _loadingStore ? 'Đang tải...' : _storeName,
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    _storeAddress.isNotEmpty
                        ? _storeAddress
                        : 'Đặt món tại bàn • POS',
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: AppRadius.pillAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _isOpen ? 'Mở cửa' : 'Tạm nghỉ',
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(13),
            boxShadow: AppShadows.primaryGlow,
          ),
          child: const Icon(
            Icons.restaurant_menu_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _loadingStore ? 'Đang tải...' : _storeName,
                softWrap: true,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                _storeAddress.isNotEmpty
                    ? _storeAddress
                    : 'Hệ thống gọi món tại bàn & Quản trị POS',
                softWrap: true,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final pills = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (!compact && _tables.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.pillAll,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.table_restaurant_rounded,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Text(
                  '$_availableTablesCount/${_tables.length} bàn trống',
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: AppRadius.pillAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _isOpen ? 'Đang mở cửa' : 'Tạm nghỉ',
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: const BoxDecoration(
            color: AppColors.surfaceInput,
            borderRadius: AppRadius.pillAll,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.call_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  _hotline,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 16 : 22,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Flexible(child: brand),
          const SizedBox(width: 12),
          Flexible(child: pills),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required IconData icon,
    required String value,
    required String label,
    Color? accent,
    bool whiteSurface = false,
  }) {
    final c = accent ?? AppColors.primaryDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      decoration: BoxDecoration(
        color: whiteSurface ? AppColors.surface : AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
        boxShadow: whiteSurface ? AppShadows.sm : null,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: c),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  value,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftHeroCard(
    BuildContext context, {
    required bool compact,
    required double cardWidth,
  }) {
    final tableValue = _tables.isEmpty
        ? 'Sẵn sàng'
        : '$_availableTablesCount/${_tables.length} bàn';
    final menuValue = _inStockProductsCount > 0
        ? '$_inStockProductsCount món ăn'
        : (_products.isNotEmpty
              ? '${_products.length} mặt hàng'
              : 'Trực tuyến');
    final areaValue = _areas.isEmpty
        ? '${_categories.isEmpty ? 3 : _categories.length} nhóm món'
        : '${_areas.length} khu vực';

    final innerWidth =
        (cardWidth - (compact ? 42.0 : 58.0)).clamp(200.0, 1200.0);
    final useFourCols = innerWidth >= 680;
    const gap = 10.0;
    final tile0 = _buildStatTile(
      icon: Icons.table_restaurant_rounded,
      value: tableValue,
      label: 'Chọn bàn tại chỗ',
      accent: AppColors.primary,
    );
    final tile1 = _buildStatTile(
      icon: Icons.restaurant_rounded,
      value: menuValue,
      label: 'Thực đơn kèm ảnh',
      accent: const Color(0xFF0284C7),
    );
    final tile2 = _buildStatTile(
      icon: Icons.layers_outlined,
      value: areaValue,
      label: 'Không gian quán',
      accent: const Color(0xFF7C3AED),
    );
    final tile3 = _buildStatTile(
      icon: Icons.verified_user_outlined,
      value: 'Riêng tư',
      label: 'Bảo mật theo máy',
      accent: AppColors.accentGold,
    );
    final Widget statsGrid = useFourCols
        ? Row(
            children: <Widget>[
              Expanded(child: tile0),
              const SizedBox(width: gap),
              Expanded(child: tile1),
              const SizedBox(width: gap),
              Expanded(child: tile2),
              const SizedBox(width: gap),
              Expanded(child: tile3),
            ],
          )
        : Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: tile0),
                  const SizedBox(width: gap),
                  Expanded(child: tile1),
                ],
              ),
              const SizedBox(height: gap),
              Row(
                children: <Widget>[
                  Expanded(child: tile2),
                  const SizedBox(width: gap),
                  Expanded(child: tile3),
                ],
              ),
            ],
          );

    return Container(
      padding: EdgeInsets.all(compact ? 20 : 28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'ĐẶT MÓN TẠI BÀN & QUẢN TRỊ POS',
                            softWrap: true,
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_loggedIn)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${_staffName.isEmpty ? 'Nhân viên' : _staffName} (${_staffRole.isEmpty ? 'POS' : _staffRole})',
                              softWrap: true,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              SizedBox(height: compact ? 16 : 18),
              Text(
                'Thưởng thức ẩm thực\ngọn nhẹ ngay tại bàn.',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: compact ? 27 : 38,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Thực khách chạm chọn bàn trống, xem hình ảnh món ăn và gửi yêu cầu thẳng xuống quầy — đội ngũ nhân sự đồng bộ sơ đồ bàn, kho hàng và thanh toán POS tức thì.',
                softWrap: true,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: compact ? 13.8 : 14.5,
                  height: 1.5,
                ),
              ),
              SizedBox(height: compact ? 18 : 20),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: <Widget>[
                  SizedBox(
                    width: compact ? double.infinity : null,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => context.go('/customer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.pillAll,
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 19),
                      label: const Text(
                        'Xem Thực đơn & Đặt món',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: compact ? double.infinity : null,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _openingStaff ? null : _openStaffPortal,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.navyDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.pillAll,
                        ),
                      ),
                      icon: _openingStaff
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.point_of_sale_rounded, size: 18),
                      label: Text(
                        _loggedIn
                            ? 'Vào không gian POS'
                            : 'Đăng nhập Nhân viên',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(top: compact ? 18 : 16),
            child: statsGrid,
          ),
        ],
      ),
    );
  }

  Widget _buildRightBentoShowcase(
    BuildContext context, {
    required bool compact,
    double? targetHeight,
  }) {
    final topHeight = targetHeight != null
        ? (targetHeight * 0.56).clamp(200.0, 320.0)
        : (compact ? 196.0 : 240.0);
    final bottomHeight = targetHeight != null
        ? (targetHeight - topHeight - 14).clamp(150.0, 240.0)
        : (compact ? 148.0 : 176.0);

    final Widget topPhotoWidget = GestureDetector(
      onTap: () => context.go('/customer'),
      child: Container(
        height: compact ? topHeight : null,
        constraints: compact ? null : BoxConstraints(minHeight: topHeight),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: AppShadows.md,
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFF064E3B), Color(0xFF059669)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Image.network(
                _heroFoodImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[Color(0xFF064E3B), Color(0xFF10B981)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.dinner_dining_rounded,
                      size: 72,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      Colors.black.withValues(alpha: 0.08),
                      Colors.black.withValues(alpha: 0.74),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: topHeight),
              child: Padding(
                padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.restaurant_rounded,
                          size: 14,
                          color: AppColors.primaryDark,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Thực khách • Đặt tại bàn',
                            softWrap: true,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              'Thực đơn trực tuyến',
                              softWrap: true,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Xem ảnh món ăn, tồn kho & chọn bàn trống',
                              softWrap: true,
                              style: TextStyle(
                                color: Color(0xFFE5E7EB),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_outward_rounded,
                          color: AppColors.textPrimary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),
          ],
        ),
      ),
    );

    final bottomDrinkCard = GestureDetector(
      onTap: () => context.go('/customer'),
      child: Container(
        height: bottomHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
          color: AppColors.surface,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.network(
              _coffeeFoodImageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFFECFDF5),
                child: const Icon(
                  Icons.local_cafe_rounded,
                  size: 44,
                  color: AppColors.primary,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.76),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(
                    'Đồ ăn & Thức uống',
                    softWrap: true,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Ghi chú khẩu vị từng món',
                    softWrap: true,
                    style: TextStyle(
                      color: Color(0xFFE5E7EB),
                      fontSize: 11.5,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final bottomPosCard = GestureDetector(
      onTap: _openingStaff ? null : _openStaffPortal,
      child: Container(
        height: bottomHeight,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.navyDark,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.point_of_sale_rounded,
                    color: AppColors.primaryLight,
                    size: 18,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white.withValues(alpha: 0.7),
                  size: 18,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Quầy POS',
                  softWrap: true,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Sơ đồ bàn, kho & doanh thu',
                  softWrap: true,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Column(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: <Widget>[
        if (compact) topPhotoWidget else Expanded(child: topPhotoWidget),
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(child: bottomDrinkCard),
            const SizedBox(width: 12),
            Expanded(child: bottomPosCard),
          ],
        ),
      ],
    );
  }

  Widget _buildWideDishPreviewCard(Map<String, String> dish) {
    final imageUrl = dish['image'] ?? '';
    final desc = (dish['description'] ?? '').trim();
    return GestureDetector(
      onTap: () => context.go('/customer'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 96,
                height: 96,
                child: imageUrl.isEmpty
                    ? Container(
                        color: AppColors.primarySoft,
                        child: const Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.primary,
                          size: 32,
                        ),
                      )
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: AppColors.primarySoft,
                          child: const Icon(
                            Icons.restaurant_rounded,
                            color: AppColors.primary,
                            size: 32,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    dish['category'] ?? '',
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dish['name'] ?? '',
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  if (desc.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      desc,
                      maxLines: 2,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          dish['price'] ?? '',
                          softWrap: true,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: const Text(
                          'Đặt món',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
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
      ),
    );
  }

  Widget _buildDishPreviewTile(Map<String, String> dish, {double? width}) {
    final imageUrl = dish['image'] ?? '';
    final imageBox = ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(
        height: width != null ? 92 : 124,
        width: double.infinity,
        child: imageUrl.isEmpty
            ? Container(
                color: AppColors.primarySoft,
                child: const Icon(
                  Icons.restaurant_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: AppColors.primarySoft,
                  child: const Icon(
                    Icons.restaurant_rounded,
                    color: AppColors.primary,
                    size: 32,
                  ),
                ),
              ),
      ),
    );
    return GestureDetector(
      onTap: () => context.go('/customer'),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
        ),
        child: Column(
          mainAxisSize: width != null ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                imageBox,
                const SizedBox(height: 8),
                Text(
                  dish['category'] ?? '',
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dish['name'] ?? '',
                  softWrap: true,
                  maxLines: 2,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Expanded(
                  child: Text(
                    dish['price'] ?? '',
                    softWrap: true,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveTablesBento() {
    final previewTables = _tables.take(6).toList();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.table_restaurant_rounded,
                  color: AppColors.primaryDark,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Sơ đồ bàn trực tiếp tại quán',
                      softWrap: true,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      _tables.isNotEmpty
                          ? 'Hiện có $_availableTablesCount/${_tables.length} bàn đang trống sẵn sàng đón khách'
                          : 'Chọn bàn trống trực tiếp khi đặt món tại quán',
                      softWrap: true,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => context.go('/customer'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Text('Chọn bàn'),
                label: const Icon(Icons.arrow_forward_rounded, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (previewTables.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < previewTables.length && i < 4; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final t = previewTables[i];
                        final rawName = '${t['table_name'] ?? '${i + 1}'}'.trim();
                        final displayName = rawName.toLowerCase().startsWith('bàn')
                            ? rawName
                            : 'Bàn $rawName';
                        final isFree =
                            '${t['status'] ?? ''}'.toUpperCase() == 'AVAILABLE';
                        final seats = int.tryParse('${t['capacity'] ?? 4}') ?? 4;
                        return GestureDetector(
                          onTap: () => context.go('/customer'),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isFree
                                  ? AppColors.background
                                  : const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isFree
                                    ? AppColors.primary.withValues(alpha: 0.28)
                                    : AppColors.warning.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: isFree
                                            ? AppColors.primarySoft
                                            : AppColors.warningBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.table_bar_rounded,
                                        size: 18,
                                        color: isFree
                                            ? AppColors.primaryDark
                                            : AppColors.warning,
                                      ),
                                    ),
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: isFree
                                            ? AppColors.success
                                            : AppColors.warning,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  displayName,
                                  softWrap: true,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '$seats chỗ ngồi',
                                  softWrap: true,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isFree
                                        ? AppColors.successBg
                                        : AppColors.warningBg,
                                    borderRadius: AppRadius.pillAll,
                                  ),
                                  child: Text(
                                    isFree ? 'Bàn trống' : 'Đang phục vụ',
                                    softWrap: true,
                                    style: TextStyle(
                                      color: isFree
                                          ? AppColors.primaryDark
                                          : AppColors.warning,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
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
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _buildStatTile(
                    icon: Icons.qr_code_scanner_rounded,
                    value: 'Đặt món nhanh',
                    label: 'Không cần đăng ký tài khoản',
                    accent: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatTile(
                    icon: Icons.sync_rounded,
                    value: 'Đồng bộ quầy',
                    label: 'Chuyển thẳng xuống thu ngân',
                    accent: const Color(0xFF0284C7),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatTile(
                    icon: Icons.lock_outline_rounded,
                    value: 'Mã đơn riêng',
                    label: 'Chỉ hiển thị trên máy khách',
                    accent: AppColors.accentGold,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildFeaturedDishesBento(bool compact) {
    final dishes = _featuredDishes;
    if (dishes.isEmpty) {
      return compact ? const SizedBox.shrink() : _buildLiveTablesBento();
    }
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: compact
            ? MainAxisAlignment.start
            : MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.primaryDark,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Món đang phục vụ',
                      softWrap: true,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Chọn món để đặt ngay tại bàn',
                      softWrap: true,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => context.go('/customer'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Text('Tất cả'),
                label: const Icon(Icons.arrow_forward_rounded, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (compact)
            dishes.length == 1
                ? _buildWideDishPreviewCard(dishes.first)
                : SizedBox(
                    height: 222,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: dishes.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, idx) =>
                          _buildDishPreviewTile(dishes[idx], width: 168),
                    ),
                  )
          else if (dishes.length <= 2)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < dishes.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 14),
                  Expanded(child: _buildWideDishPreviewCard(dishes[i])),
                ],
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < dishes.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: _buildDishPreviewTile(dishes[i])),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildQuickStepsBento(bool compact) {
    Widget stepRow(String numStr, String title, String desc, IconData icon) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              numStr,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.22,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  softWrap: true,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(icon, size: 17, color: AppColors.textMuted),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.navyDark,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.primaryLight,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Quy trình 3 bước',
                      softWrap: true,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      'Nhanh gọn cho khách tại bàn',
                      softWrap: true,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          stepRow(
            '01',
            'Chọn đúng bàn đang trống',
            'Bàn đang có khách tự động khóa chống chọn nhầm.',
            Icons.table_bar_outlined,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          stepRow(
            '02',
            'Chọn món & Ghi chú khẩu vị',
            'Tự khóa món hết kho, thêm ghi chú ít cay / ít đá.',
            Icons.ramen_dining_outlined,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          stepRow(
            '03',
            'Nhận mã đơn KH-xxxx riêng tư',
            'Chỉ hiển thị trên đúng thiết bị của bạn.',
            Icons.verified_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildPhonePortal(BuildContext context) {
    final tableValue = _tables.isEmpty
        ? 'Sẵn sàng'
        : '$_availableTablesCount/${_tables.length} bàn';
    final menuValue = _inStockProductsCount > 0
        ? '$_inStockProductsCount món ăn'
        : (_products.isNotEmpty
              ? '${_products.length} mặt hàng'
              : 'Trực tuyến');

    final visualHero = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.md,
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF064E3B), Color(0xFF059669)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: Image.network(
              _heroFoodImageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[Color(0xFF064E3B), Color(0xFF047857)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    const Color(0xFF042F2E).withValues(alpha: 0.34),
                    const Color(0xFF061512).withValues(alpha: 0.88),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 13,
                              color: AppColors.primaryDark,
                            ),
                            SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Đặt món tại bàn',
                                softWrap: true,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_tables.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.92),
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          '$_availableTablesCount/${_tables.length} bàn trống',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 38),
                const Text(
                  'Thưởng thức ẩm thực\ngọn nhẹ ngay tại bàn.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23.5,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Chọn bàn trống, xem ảnh món ăn và gửi yêu cầu thẳng xuống quầy thu ngân chỉ trong vài chạm.',
                  style: TextStyle(
                    color: Color(0xFFE5E7EB),
                    fontSize: 12.8,
                    height: 1.42,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => context.go('/customer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded, size: 19),
                    label: const Text(
                      'Xem Thực đơn & Đặt món',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final quickGrid = Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _buildStatTile(
                whiteSurface: true,
                icon: Icons.table_restaurant_rounded,
                value: tableValue,
                label: 'Chọn bàn tại chỗ',
                accent: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                whiteSurface: true,
                icon: Icons.restaurant_rounded,
                value: menuValue,
                label: 'Thực đơn kèm ảnh',
                accent: const Color(0xFF0284C7),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _buildStatTile(
                whiteSurface: true,
                icon: Icons.tune_rounded,
                value: 'Khẩu vị riêng',
                label: 'Ít đá, ít cay',
                accent: const Color(0xFF7C3AED),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatTile(
                whiteSurface: true,
                icon: Icons.verified_user_outlined,
                value: 'Mã KH riêng',
                label: 'Bảo mật theo máy',
                accent: AppColors.accentGold,
              ),
            ),
          ],
        ),
      ],
    );

    final staffCard = Material(
      color: AppColors.navyDark,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: _openingStaff ? null : _openStaffPortal,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.point_of_sale_rounded,
                  color: AppColors.primaryLight,
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _loggedIn
                          ? 'Quầy POS & Quản trị'
                          : 'Nhân viên & Quản lý',
                      softWrap: true,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _loggedIn
                          ? '${_staffName.isEmpty ? 'Nhân viên' : _staffName} (${_staffRole.isEmpty ? 'POS' : _staffRole})'
                          : 'Thu ngân, sơ đồ bàn & báo cáo',
                      softWrap: true,
                      style: TextStyle(
                        color: _loggedIn
                            ? AppColors.primaryLight
                            : Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.5,
                        height: 1.25,
                        fontWeight: _loggedIn
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _loggedIn
                      ? AppColors.primary
                      : Colors.white.withValues(alpha: 0.13),
                  borderRadius: AppRadius.pillAll,
                ),
                child: _openingStaff
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            _loggedIn ? 'Mở POS' : 'Đăng nhập',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );

    final hotlineBar = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const Icon(
            Icons.support_agent_rounded,
            size: 16,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              'Hỗ trợ tại quầy: $_hotline',
              softWrap: true,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    final hasRealDishes = _featuredDishes.isNotEmpty;

    return Column(
      children: <Widget>[
        visualHero,
        const SizedBox(height: 12),
        quickGrid,
        const SizedBox(height: 12),
        staffCard,
        if (hasRealDishes) ...<Widget>[
          const SizedBox(height: 12),
          _buildFeaturedDishesBento(true),
        ],
        const SizedBox(height: 12),
        _buildQuickStepsBento(true),
        const SizedBox(height: 12),
        hotlineBar,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: <Widget>[
          Positioned(
            top: -120,
            left: -90,
            child: IgnorePointer(
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      AppColors.primary.withValues(alpha: 0.11),
                      AppColors.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -140,
            right: -100,
            child: IgnorePointer(
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: <Color>[
                      const Color(0xFF0284C7).withValues(alpha: 0.08),
                      const Color(0xFF0284C7).withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final isPhone = width < 700;
                final compact = width < 960;
                final hPad = isPhone
                    ? 14.0
                    : (compact ? 18.0 : (width * 0.022).clamp(20.0, 36.0));
                final vPad = isPhone ? 10.0 : (compact ? 14.0 : 18.0);
                final contentWidth =
                    (width - hPad * 2).clamp(280.0, 1660.0);
                final leftHeroWidth = (contentWidth - 18) * (12 / 22);
                final needTwoStatRows = (leftHeroWidth - 58) < 560;
                final desktopHeroHeight = needTwoStatRows
                    ? 508.0
                    : (height * 0.48).clamp(436.0, 520.0);
                final desktopBottomHeight =
                    (height * 0.33).clamp(296.0, 340.0);

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: vPad,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 1660,
                        minHeight: compact
                            ? 0
                            : (height - vPad * 2).clamp(0.0, 2000.0),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Column(
                            children: <Widget>[
                              _buildNavbar(compact, isPhone: isPhone),
                              if (_storeError != null) ...<Widget>[
                                const SizedBox(height: 12),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warningBg,
                                    borderRadius: AppRadius.mdAll,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      const Icon(
                                        Icons.info_outline_rounded,
                                        color: AppColors.warning,
                                        size: 19,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Chưa đồng bộ được thông tin quán: $_storeError',
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: _loadStore,
                                        child: const Text('Thử lại'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              SizedBox(height: isPhone ? 12 : (compact ? 14 : 18)),
                              if (isPhone)
                                _buildPhonePortal(context)
                              else if (compact) ...<Widget>[
                                _buildLeftHeroCard(
                                  context,
                                  compact: true,
                                  cardWidth: contentWidth,
                                ),
                                const SizedBox(height: 14),
                                _buildRightBentoShowcase(
                                  context,
                                  compact: true,
                                ),
                                if (_featuredDishes.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 14),
                                  _buildFeaturedDishesBento(true),
                                ],
                                const SizedBox(height: 14),
                                _buildQuickStepsBento(true),
                              ] else ...<Widget>[
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: desktopHeroHeight,
                                  ),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Expanded(
                                          flex: 12,
                                          child: _buildLeftHeroCard(
                                            context,
                                            compact: false,
                                            cardWidth: leftHeroWidth,
                                          ),
                                        ),
                                        const SizedBox(width: 18),
                                        Expanded(
                                          flex: 10,
                                          child: _buildRightBentoShowcase(
                                            context,
                                            compact: false,
                                            targetHeight: desktopHeroHeight,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: desktopBottomHeight,
                                  ),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Expanded(
                                          flex: 14,
                                          child: _buildFeaturedDishesBento(
                                            false,
                                          ),
                                        ),
                                        const SizedBox(width: 18),
                                        Expanded(
                                          flex: 8,
                                          child: _buildQuickStepsBento(false),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(
                              _footerNote,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
