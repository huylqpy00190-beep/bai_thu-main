import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  static const String _heroFoodImageUrl =
      'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&w=1100&q=80';
  static const String _coffeeFoodImageUrl =
      'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=700&q=80';

  Map<String, dynamic> _store = const <String, dynamic>{};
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

  String get _footerNote {
    final note = (_store['receipt_footer'] ?? '').toString().trim();
    return note.isEmpty
        ? 'Trải nghiệm gọi món hiện đại • Quản lý bán hàng POS tinh gọn'
        : note;
  }

  Widget _buildFloatingNavbar(bool compact) {
    final statusColor = _isOpen ? AppColors.success : AppColors.warning;
    final statusBg = _isOpen ? AppColors.successBg : AppColors.warningBg;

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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              if (_storeAddress.isNotEmpty)
                Text(
                  _storeAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
          decoration: BoxDecoration(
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 14 : 20,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                brand,
                const SizedBox(height: 10),
                pills,
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Flexible(child: brand),
                const SizedBox(width: 16),
                pills,
              ],
            ),
    );
  }

  Widget _buildLeftHeroPitch(BuildContext context, bool compact) {
    return Container(
      padding: EdgeInsets.all(compact ? 22 : 36),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                    'ĐẶT MÓN TẠI BÀN & QUẢN LÝ NHÀ HÀNG',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 18 : 24),
          Text(
            'Thưởng thức ẩm thực\ngọn nhẹ ngay tại bàn.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: compact ? 28 : 42,
              fontWeight: FontWeight.w900,
              height: 1.12,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Xem thực đơn trực quan kèm hình ảnh, chọn bàn trống chỉ trong vài chạm — hoặc đăng nhập quầy thu ngân POS để điều phối đơn hàng tức thì.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: compact ? 14 : 15.5,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 26),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              SizedBox(
                width: compact ? double.infinity : null,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => context.go('/customer'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_rounded, size: 20),
                  label: const Text(
                    'Xem Thực đơn & Đặt món',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              SizedBox(
                width: compact ? double.infinity : null,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _openingStaff ? null : _openStaffPortal,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navyDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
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
                      : const Icon(Icons.point_of_sale_rounded, size: 19),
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
          if (_loggedIn) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.successBg,
                borderRadius: AppRadius.pillAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Đang đăng nhập: ${_staffName.isEmpty ? 'Nhân viên' : _staffName} (${_staffRole.isEmpty ? 'STAFF' : _staffRole})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          const Divider(height: 1),
          const SizedBox(height: 18),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: <Widget>[
              _miniHighlight(Icons.bolt_rounded, 'Gọi món trong 30 giây'),
              _miniHighlight(Icons.lock_outline_rounded, 'Mã đơn riêng tư'),
              _miniHighlight(Icons.sync_rounded, 'Đồng bộ quầy tức thì'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniHighlight(IconData icon, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14.5, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );

  Widget _buildRightBentoShowcase(BuildContext context, bool compact) {
    final mainPhotoCard = GestureDetector(
      onTap: () => context.go('/customer'),
      child: Container(
        height: compact ? 210 : 252,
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
          fit: StackFit.expand,
          children: <Widget>[
            Image.network(
              _heroFoodImageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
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
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.10),
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Padding(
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
                      color: Colors.white.withValues(alpha: 0.92),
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
                            'Thực khách • Không cần tài khoản',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Xem ảnh món ăn, tồn kho & chọn bàn trống ngay',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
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
          ],
        ),
      ),
    );

    final bottomDrinkCard = GestureDetector(
      onTap: () => context.go('/customer'),
      child: Container(
        height: 176,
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
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFECFDF5),
                child: const Icon(
                  Icons.local_cafe_rounded,
                  size: 48,
                  color: AppColors.primary,
                ),
              ),
            ),
            DecoratedBox(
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
            const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(
                    'Đồ ăn & Thức uống',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Ghi chú ít đá, ít cay tùy ý',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFFE5E7EB),
                      fontSize: 12,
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
        height: 176,
        padding: const EdgeInsets.all(18),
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
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.point_of_sale_rounded,
                    color: AppColors.primaryLight,
                    size: 20,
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
                  'Quầy POS & Quản trị',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sơ đồ bàn, thanh toán, kho & doanh thu',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Column(
      children: <Widget>[
        mainPhotoCard,
        const SizedBox(height: 14),
        if (compact)
          Column(
            children: <Widget>[
              bottomDrinkCard,
              const SizedBox(height: 12),
              bottomPosCard,
            ],
          )
        else
          Row(
            children: <Widget>[
              Expanded(child: bottomDrinkCard),
              const SizedBox(width: 14),
              Expanded(child: bottomPosCard),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 900;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 14 : 28,
                vertical: compact ? 14 : 22,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    children: <Widget>[
                      _buildFloatingNavbar(compact),
                      if (_storeError != null) ...<Widget>[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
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
                      SizedBox(height: compact ? 16 : 24),
                      if (compact)
                        Column(
                          children: <Widget>[
                            _buildLeftHeroPitch(context, true),
                            const SizedBox(height: 16),
                            _buildRightBentoShowcase(context, true),
                          ],
                        )
                      else
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(
                                flex: 11,
                                child: _buildLeftHeroPitch(context, false),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 10,
                                child: _buildRightBentoShowcase(context, false),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),
                      Text(
                        _footerNote,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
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
    );
  }
}
