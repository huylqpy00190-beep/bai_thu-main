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
        ? 'Không gian ẩm thực tinh tế cho thực khách • Vận hành chuẩn xác cho đội ngũ'
        : note;
  }

  Widget _buildHeroSection(BuildContext context, bool compact) {
    final statusDotColor =
        _isOpen ? const Color(0xFF34D399) : const Color(0xFFFBBF24);

    final brandRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFFE0A84B), Color(0xFFC98A2C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.restaurant_menu_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 13),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _loadingStore ? 'Đang tải thương hiệu...' : _storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              if (_storeAddress.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.location_on_outlined,
                      size: 13.5,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _storeAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.76),
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final badges = Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusDotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                _isOpen ? 'Đang mở cửa' : 'Tạm nghỉ',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.phone_in_talk_rounded,
                size: 14.5,
                color: Color(0xFFF6C979),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Hotline: $_hotline',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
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
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            Color(0xFF0E1830),
            Color(0xFF192C5A),
            Color(0xFF2846B8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentGold.withValues(alpha: 0.10),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 16 : 28,
                    compact ? 14 : 20,
                    compact ? 16 : 28,
                    compact ? 28 : 42,
                  ),
                  child: Column(
                    children: <Widget>[
                      if (compact)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            brandRow,
                            const SizedBox(height: 12),
                            badges,
                          ],
                        )
                      else
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Flexible(child: brandRow),
                            const SizedBox(width: 16),
                            badges,
                          ],
                        ),
                      SizedBox(height: compact ? 24 : 36),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(
                            color: const Color(0xFFF6C979).withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Text(
                          'ẨM THỰC TẠI BÀN • QUẢN TRỊ NHÀ HÀNG HIỆN ĐẠI',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFF9DBA1),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Chào mừng đến với $_storeName',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 26 : 38,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Text(
                          'Thưởng thức thực đơn trực quan ngay tại bàn hoặc đăng nhập vào không gian vận hành POS chuyên nghiệp dành cho nhân sự.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: compact ? 14 : 15.5,
                            height: 1.55,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortalCard({
    required IconData icon,
    required List<Color> medallionGradient,
    required Color accentColor,
    required Color accentSoftColor,
    required String badgeLabel,
    required String title,
    required String subtitle,
    required List<String> features,
    required String ctaLabel,
    required VoidCallback? onTap,
    required bool isPrimaryCta,
    Widget? extraStatus,
    bool busy = false,
    bool compact = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: isPrimaryCta
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.border,
          width: isPrimaryCta ? 1.4 : 1,
        ),
        boxShadow: AppShadows.md,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.xlAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.xlAll,
          child: Padding(
            padding: EdgeInsets.all(compact ? 20 : 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: medallionGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(17),
                          boxShadow: AppShadows.sm,
                        ),
                        child: Icon(icon, color: Colors.white, size: 27),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accentSoftColor,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          badgeLabel,
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14.2,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      for (int i = 0; i < features.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 9),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.check_circle_rounded,
                              size: 17,
                              color: accentColor,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                features[i],
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (extraStatus != null) ...<Widget>[
                  const SizedBox(height: 12),
                  extraStatus,
                ],
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: isPrimaryCta
                      ? ElevatedButton.icon(
                          onPressed: onTap,
                          icon: busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 19,
                                ),
                          label: Text(ctaLabel),
                        )
                      : FilledButton.icon(
                          onPressed: onTap,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.navyDark,
                            foregroundColor: Colors.white,
                            shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.mdAll,
                            ),
                          ),
                          icon: busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.login_rounded, size: 19),
                          label: Text(ctaLabel),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 860;
          return SingleChildScrollView(
            child: Column(
              children: <Widget>[
                _buildHeroSection(context, compact),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 28,
                    vertical: compact ? 22 : 34,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Column(
                        children: <Widget>[
                          if (_storeError != null) ...<Widget>[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 18),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningBg,
                                borderRadius: AppRadius.mdAll,
                                border: Border.all(
                                  color: AppColors.warning.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.info_outline_rounded,
                                    color: AppColors.warning,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Chưa đồng bộ được thông tin quán mới nhất: $_storeError',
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
                          if (compact)
                            Column(
                              children: <Widget>[
                                _buildCustomerPortalCard(compact: true),
                                const SizedBox(height: 18),
                                _buildStaffPortalCard(compact: true),
                              ],
                            )
                          else
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Expanded(child: _buildCustomerPortalCard()),
                                  const SizedBox(width: 24),
                                  Expanded(child: _buildStaffPortalCard()),
                                ],
                              ),
                            ),
                          const SizedBox(height: 28),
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
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCustomerPortalCard({bool compact = false}) => _buildPortalCard(
        icon: Icons.menu_book_rounded,
        medallionGradient: const <Color>[
          AppColors.primary,
          AppColors.primaryDark,
        ],
        accentColor: AppColors.primaryDark,
        accentSoftColor: AppColors.primarySoft,
        badgeLabel: 'KHÔNG CẦN ĐĂNG NHẬP',
        title: 'Dành cho Khách hàng',
        subtitle:
            'Khám phá thực đơn kèm hình ảnh trực quan, chọn bàn trống và gửi yêu cầu gọi món ngay tại bàn.',
        features: const <String>[
          'Xem thực đơn kèm ảnh món ăn, mô tả và tồn kho thực tế',
          'Chọn bàn đang trống & ghi chú khẩu vị riêng cho từng món',
          'Nhận mã đơn riêng tư trên chính thiết bị của bạn',
        ],
        ctaLabel: 'Vào Trang Khách hàng',
        isPrimaryCta: true,
        compact: compact,
        onTap: () => context.go('/customer'),
      );

  Widget _buildStaffPortalCard({bool compact = false}) => _buildPortalCard(
        icon: Icons.point_of_sale_rounded,
        medallionGradient: const <Color>[
          AppColors.navyDark,
          AppColors.navyMid,
        ],
        accentColor: AppColors.navyDark,
        accentSoftColor: AppColors.surfaceAlt,
        badgeLabel: _loggedIn ? 'ĐÃ ĐĂNG NHẬP' : 'NỘI BỘ NHÀ HÀNG',
        title: 'Cổng Nhân viên & Quản lý',
        subtitle:
            'Thu ngân POS tại quầy, tiếp nhận đơn bàn theo thời gian thực, quản lý thực đơn, nhân sự và doanh thu.',
        features: const <String>[
          'Sơ đồ bàn trực quan, gọi thêm món & thanh toán nhanh',
          'Quản lý mặt hàng, tồn kho, giờ vàng & mã ưu đãi',
          'Báo cáo tổng quan kinh doanh, phân quyền & sao lưu',
        ],
        extraStatus: _loggedIn
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Phiên hiện tại: ${_staffName.isEmpty ? 'Nhân viên' : _staffName} (${_staffRole.isEmpty ? 'STAFF' : _staffRole})',
                        style: const TextStyle(
                          color: AppColors.success,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : null,
        ctaLabel: _loggedIn ? 'Vào không gian làm việc' : 'Đăng nhập Nhân viên',
        isPrimaryCta: false,
        busy: _openingStaff,
        compact: compact,
        onTap: _openingStaff ? null : _openStaffPortal,
      );
}
