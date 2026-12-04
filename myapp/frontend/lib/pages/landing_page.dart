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
        ? 'Trải nghiệm ẩm thực thuận tiện cho thực khách • Vận hành tinh gọn cho đội ngũ'
        : note;
  }

  Widget _buildHeader(BuildContext context, bool compact) {
    final brandRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(14),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.24),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.restaurant_menu_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 14),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _loadingStore ? 'Đang tải thương hiệu...' : _storeName,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              if (_storeAddress.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _storeAddress,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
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

    final statusColor = _isOpen ? AppTheme.success : AppTheme.warning;
    final statusBg = _isOpen ? AppTheme.successBg : AppTheme.warningBg;

    final badges = Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                _isOpen ? 'Đang mở cửa' : 'Tạm nghỉ',
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.phone_in_talk_rounded,
                size: 15,
                color: AppTheme.primary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Hotline: $_hotline',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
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
        color: AppTheme.surface,
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 16 : 28,
              vertical: 16,
            ),
            child: compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      brandRow,
                      const SizedBox(height: 12),
                      badges,
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(child: brandRow),
                      const SizedBox(width: 16),
                      badges,
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortalCard({
    required IconData icon,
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
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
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
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: accentSoftColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(icon, color: accentColor, size: 28),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: accentSoftColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 14.5,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 20),
              for (final item in features) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: accentColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (extraStatus != null) ...<Widget>[
                const SizedBox(height: 8),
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
                            : const Icon(Icons.arrow_forward_rounded, size: 19),
                        label: Text(ctaLabel),
                      )
                    : OutlinedButton.icon(
                        onPressed: onTap,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textPrimary,
                          side: const BorderSide(
                            color: AppTheme.textPrimary,
                            width: 1.3,
                          ),
                        ),
                        icon: busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.textPrimary,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 860;
          return Column(
            children: <Widget>[
              _buildHeader(context, compact),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 28,
                    vertical: compact ? 24 : 44,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Column(
                        children: <Widget>[
                          if (_storeError != null) ...<Widget>[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 20),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.warningBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      AppTheme.warning.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.info_outline_rounded,
                                    color: AppTheme.warning,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Chưa đồng bộ được thông tin quán mới nhất: $_storeError',
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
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
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppTheme.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Text(
                              'CỔNG CHÀO PHÂN LUỒNG KHÁCH HÀNG & VẬN HÀNH POS',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.primaryDark,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Chào mừng đến với $_storeName',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: compact ? 28 : 40,
                              fontWeight: FontWeight.w800,
                              height: 1.18,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 660),
                            child: const Text(
                              'Chọn không gian phù hợp để xem thực đơn, gọi món trực tiếp tại bàn hoặc đăng nhập vào hệ thống quản lý bán hàng POS.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 15.5,
                                height: 1.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 36),
                          if (compact)
                            Column(
                              children: <Widget>[
                                _buildCustomerPortalCard(compact: true),
                                const SizedBox(height: 20),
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
                          const SizedBox(height: 32),
                          Text(
                            _footerNote,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12.5,
                            ),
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
    );
  }

  Widget _buildCustomerPortalCard({bool compact = false}) => _buildPortalCard(
        icon: Icons.menu_book_rounded,
        accentColor: AppTheme.primary,
        accentSoftColor: AppTheme.primarySoft,
        badgeLabel: 'KHÔNG CẦN ĐĂNG NHẬP',
        title: 'Dành cho Khách hàng',
        subtitle:
            'Xem thực đơn trực tuyến, gọi món tại bàn nhanh chóng và theo dõi trạng thái đơn hàng theo thời gian thực.',
        features: const <String>[
          'Xem thực đơn trực tuyến kèm giá, mô tả và hình ảnh',
          'Chọn bàn trống & gửi yêu cầu gọi món hoặc đặt bàn ngay',
          'Tra cứu nhanh trạng thái món đang chế biến',
        ],
        ctaLabel: 'Vào Trang Khách hàng',
        isPrimaryCta: true,
        compact: compact,
        onTap: () => context.go('/customer'),
      );

  Widget _buildStaffPortalCard({bool compact = false}) => _buildPortalCard(
        icon: Icons.point_of_sale_rounded,
        accentColor: AppTheme.textPrimary,
        accentSoftColor: AppTheme.surfaceAlt,
        badgeLabel: _loggedIn ? 'ĐÃ ĐĂNG NHẬP' : 'NỘI BỘ NHÀ HÀNG',
        title: 'Cổng Nhân viên & Quản lý',
        subtitle:
            'Bán hàng POS, tiếp nhận đơn gọi món từ khách, quản lý bàn, kho hàng, nhân sự và báo cáo doanh thu.',
        features: const <String>[
          'Màn hình bán hàng POS & theo dõi bàn đang phục vụ',
          'Quản lý thực đơn, tồn kho, khách hàng & mã giảm giá',
          'Báo cáo doanh thu, phân quyền và sao lưu dữ liệu',
        ],
        extraStatus: _loggedIn
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: AppTheme.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Phiên hiện tại: ${_staffName.isEmpty ? 'Nhân viên' : _staffName} (${_staffRole.isEmpty ? 'STAFF' : _staffRole})',
                        style: const TextStyle(
                          color: AppTheme.success,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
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
