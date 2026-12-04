import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';

class LoginPage extends StatefulWidget {
  final bool registerMode;
  const LoginPage({super.key, this.registerMode = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool loading = false;
  bool showPassword = false;
  String? error;
  String _storeName = 'RESTAURANT POS';

  @override
  void initState() {
    super.initState();
    _loadStoreBrand();
  }

  Future<void> _loadStoreBrand() async {
    try {
      final store = await Api.getPublicStore();
      final fetched = (store['store_name'] ?? '').toString().trim();
      if (fetched.isNotEmpty && mounted) {
        setState(() => _storeName = fetched.toUpperCase());
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!(form.currentState?.validate() ?? false)) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final registering = widget.registerMode;
      final data = await Api.post(
        registering ? '/register' : '/login',
        <String, dynamic>{
          'email': email.text.trim(),
          'password': password.text,
          if (registering) 'name': name.text.trim(),
        },
      ) as Map;
      await AuthStore.save(data);
      final targetRoute = await AuthStore.landingRouteForStaff();
      if (mounted) context.go(targetRoute);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget _brandPanel() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              Color(0xFF0D162C),
              Color(0xFF172852),
              Color(0xFF2845B5),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: -80,
              right: -60,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accentGold.withValues(alpha: 0.16),
                    width: 34,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 38, 36, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: <Color>[
                              Color(0xFFE0A84B),
                              Color(0xFFC98A2C),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _storeName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: const Color(0xFFF6C979).withValues(alpha: 0.38),
                      ),
                    ),
                    child: const Text(
                      'KHÔNG GIAN VẬN HÀNH NỘI BỘ',
                      style: TextStyle(
                        color: Color(0xFFF9DBA1),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Vận hành nhà hàng\nchuẩn xác & tinh tế.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 33,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Tiếp nhận yêu cầu gọi món tại bàn, điều phối thu ngân POS, kiểm soát tồn kho và theo dõi doanh thu tức thì.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.84),
                      fontSize: 14.5,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      _featureChip(
                        Icons.point_of_sale_rounded,
                        'Thu ngân nhanh',
                      ),
                      _featureChip(
                        Icons.table_restaurant_rounded,
                        'Đồng bộ sơ đồ bàn',
                      ),
                      _featureChip(Icons.insights_rounded, 'Báo cáo trực quan'),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'DÀNH CHO THU NGÂN • QUẢN LÝ • QUẢN TRỊ VIÊN',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 11,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _featureChip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.11),
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: const Color(0xFFF6C979), size: 15.5),
            const SizedBox(width: 7),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );

  Widget _authForm(BuildContext context, {required bool compact}) {
    final registering = widget.registerMode;
    return Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                TextButton.icon(
                  onPressed: loading ? null : () => context.go('/'),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.surfaceInput,
                    foregroundColor: AppColors.textPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text('Quay lại Trang chủ'),
                ),
                if (compact)
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[AppColors.navyDark, AppColors.primary],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            registering ? 'Tạo tài khoản nhân viên' : 'Đăng nhập hệ thống',
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            registering
                ? 'Đăng ký tài khoản thu ngân để bắt đầu ca làm việc.'
                : 'Nhập email và mật khẩu nội bộ để truy cập quầy POS hoặc bảng điều khiển quản lý.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (registering) ...<Widget>[
            TextFormField(
              controller: name,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Họ và tên',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
              ),
              validator: (value) => (value == null || value.trim().length < 2)
                  ? 'Nhập họ tên (ít nhất 2 ký tự)'
                  : null,
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email nhân viên',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (value) {
              final v = value?.trim() ?? '';
              return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                  ? null
                  : 'Email không hợp lệ';
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: password,
            obscureText: !showPassword,
            textInputAction:
                registering ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: (_) {
              if (!registering) submit();
            },
            decoration: InputDecoration(
              labelText: 'Mật khẩu',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                onPressed: () => setState(() => showPassword = !showPassword),
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (value) =>
                (value ?? '').length < (registering ? 8 : 1)
                    ? registering
                        ? 'Mật khẩu cần tối thiểu 8 ký tự'
                        : 'Vui lòng nhập mật khẩu'
                    : null,
          ),
          if (registering) ...<Widget>[
            const SizedBox(height: 14),
            TextFormField(
              controller: confirmPassword,
              obscureText: !showPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => submit(),
              decoration: const InputDecoration(
                labelText: 'Nhập lại mật khẩu',
                prefixIcon: Icon(Icons.lock_reset_rounded, size: 20),
              ),
              validator: (value) => value != password.text
                  ? 'Mật khẩu nhập lại chưa khớp'
                  : null,
            ),
          ],
          if (error != null) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      error!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: loading ? null : submit,
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      registering ? 'Tạo tài khoản' : 'Đăng nhập',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceInput,
              borderRadius: AppRadius.mdAll,
            ),
            child: const Row(
              children: <Widget>[
                Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tài khoản nhân viên và quản lý được cấp trực tiếp bởi Quản trị viên.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 900;
              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(compact ? 16 : 32),
                  child: compact
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppRadius.xlAll,
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppShadows.md,
                            ),
                            padding: const EdgeInsets.all(24),
                            child: _authForm(context, compact: true),
                          ),
                        )
                      : ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 980,
                            minHeight: 600,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppShadows.lg,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Expanded(flex: 10, child: _brandPanel()),
                                  Expanded(
                                    flex: 10,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 44,
                                        vertical: 38,
                                      ),
                                      child: Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 390,
                                          ),
                                          child: _authForm(
                                            context,
                                            compact: false,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              );
            },
          ),
        ),
      );
}
