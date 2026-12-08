import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import '../core/auth_store.dart';
import '../core/customer_web_launcher.dart';

class LoginPage extends StatefulWidget {
  final bool registerMode;
  const LoginPage({super.key, this.registerMode = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Đồng bộ trực tiếp với hình ảnh Hero chủ đạo trên Website thực khách (HeroSection.tsx)
  static const String _customerHeroImageUrl =
      'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=1400&q=85';
  static const String _customerStoryInsetUrl =
      'https://images.unsplash.com/photo-1600891964092-4316c288032e?auto=format&fit=crop&w=600&q=85';

  static const Color _hearthEspresso = Color(0xFF16100C);
  static const Color _hearthGold = Color(0xFFF2C478);
  static const Color _hearthAmber = Color(0xFFE3A24A);
  static const Color _hearthEmber = Color(0xFFD4553B);

  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool loading = false;
  bool showPassword = false;
  String? error;
  String _storeName = "L'Âme & Lửa";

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
        setState(() => _storeName = fetched);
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

  Future<void> _goToCustomerWebsite() async {
    final launched = await CustomerWebLauncher.openCustomerWebsite();
    if (!launched && mounted) {
      final target = CustomerWebLauncher.resolveCustomerUrl();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Kunden-Website läuft unter $target',
                'Customer website is available at $target',
                'Website khách hàng đang hoạt động tại $target',
              ),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
    }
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

  Widget _brandCrestBadge() => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: _hearthEspresso.withValues(alpha: 0.68),
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: _hearthGold.withValues(alpha: 0.38),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.local_fire_department_rounded,
              color: _hearthGold,
              size: 17,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                _storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFFAF3EB),
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _compactBrandBanner() => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 136,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.network(
                _customerHeroImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[Color(0xFF2B1B13), _hearthEspresso],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      _hearthEspresso.withValues(alpha: 0.22),
                      _hearthEspresso.withValues(alpha: 0.84),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    _brandCrestBadge(),
                    Text(
                      tr(
                        'Holzkohlegrill • Live-Verwaltung & POS',
                        'Wood-Fire Grill • Live Admin & POS',
                        'Bếp lửa than hồng • Điều hành & POS đồng bộ trực tiếp',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFAF3EB),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _brandPanel() => ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.network(
              _customerHeroImageUrl,
              fit: BoxFit.cover,
              alignment: const Alignment(0.15, 0.0),
              errorBuilder: (_, _, _) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[Color(0xFF2B1B13), _hearthEspresso],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            // Ánh lửa hổ phách ấm đồng bộ phong cách Hearth & Indochine Bistro của Website khách
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.75, -0.55),
                  radius: 1.15,
                  colors: <Color>[
                    _hearthAmber.withValues(alpha: 0.24),
                    _hearthEmber.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    _hearthEspresso.withValues(alpha: 0.20),
                    _hearthEspresso.withValues(alpha: 0.52),
                    _hearthEspresso.withValues(alpha: 0.92),
                  ],
                  stops: const <double>[0.0, 0.48, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(child: _brandCrestBadge()),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _hearthAmber.withValues(alpha: 0.20),
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(
                            color: _hearthGold.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          tr(
                            'GRILL & WEIN',
                            'FIRE & WINE',
                            'BẾP LỬA & VANG',
                          ),
                          style: const TextStyle(
                            color: _hearthGold,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Khung ảnh phụ đồng bộ góc ẩm thực từ Trang chủ Website khách
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _hearthEspresso.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _hearthGold.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 54,
                            height: 54,
                            child: Image.network(
                              _customerStoryInsetUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: const Color(0xFF2B1B13),
                                child: const Icon(
                                  Icons.restaurant_rounded,
                                  color: _hearthGold,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                tr(
                                  'SYNCHRON MIT DER GÄSTE-WEBSITE',
                                  'SYNCED WITH CUSTOMER WEBSITE',
                                  'ĐỒNG BỘ CÙNG WEBSITE THỰC KHÁCH',
                                ),
                                style: const TextStyle(
                                  color: _hearthGold,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                tr(
                                  'Tischreservierungen, Wunschbereiche und Vorbestellungen fließen direkt an Empfang & Kasse.',
                                  'Table bookings, chosen areas, and pre-orders flow directly to reception & POS.',
                                  'Lịch đặt bàn, khu vực khách chọn và món đặt trước chuyển thẳng về quầy lễ tân & POS.',
                                ),
                                style: TextStyle(
                                  color: const Color(0xFFFAF3EB)
                                      .withValues(alpha: 0.88),
                                  fontSize: 12.2,
                                  height: 1.38,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    tr(
                      'Kasse & Restaurant\nschnell, klar & intuitiv.',
                      'POS & Restaurant\nfast, clean & intuitive.',
                      'Quản lý quầy POS\nnhanh, sạch & trực quan.',
                    ),
                    style: const TextStyle(
                      color: Color(0xFFFAF3EB),
                      fontSize: 30,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr(
                      'Tischbestellungen, Speisekarte, Lagerbestand und Umsätze in Echtzeit synchronisieren (€).',
                      'Sync dine-in orders, menu catalog, inventory, and revenue reports in real time (€).',
                      'Đồng bộ đơn đặt món tại bàn, quản lý thực đơn, tồn kho và đối soát doanh thu theo thời gian thực.',
                    ),
                    style: TextStyle(
                      color: const Color(0xFFEBDCCB).withValues(alpha: 0.88),
                      fontSize: 13.8,
                      height: 1.52,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _featureChip(
                        Icons.point_of_sale_rounded,
                        tr('1-Klick Kasse', '1-Tap POS', 'Bán POS 1 chạm'),
                      ),
                      _featureChip(
                        Icons.table_restaurant_rounded,
                        tr('Tischplan', 'Table Map', 'Sơ đồ bàn'),
                      ),
                      _featureChip(
                        Icons.insights_rounded,
                        tr('Live-Berichte', 'Live Reports', 'Báo cáo trực tiếp'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _featureChip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: _hearthEspresso.withValues(alpha: 0.58),
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: _hearthGold.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: _hearthGold, size: 15),
            const SizedBox(width: 6),
            Text(
              text,
              style: const TextStyle(
                color: Color(0xFFFAF3EB),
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
          if (compact) ...<Widget>[
            _compactBrandBanner(),
            const SizedBox(height: 18),
          ],
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Tooltip(
                  message: tr(
                    'Zur Website für Restaurantgäste wechseln',
                    'Switch to Customer Website',
                    'Chuyển sang giao diện Website dành cho thực khách',
                  ),
                  child: TextButton.icon(
                    onPressed: loading ? null : _goToCustomerWebsite,
                    style: TextButton.styleFrom(
                      backgroundColor: AppColors.surfaceInput,
                      foregroundColor: AppColors.textPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.pillAll,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 17),
                    label: Text(
                      tr(
                        'Kunden-Website',
                        'Customer Site',
                        'Trang khách hàng',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                AppLanguageSwitcher(compact: compact),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            registering
                ? tr(
                    'Mitarbeiterkonto erstellen',
                    'Create Staff Account',
                    'Tạo tài khoản nhân viên',
                  )
                : tr(
                    'Mitarbeiter-Anmeldung',
                    'Staff Portal Sign In',
                    'Đăng nhập nội bộ',
                  ),
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            registering
                ? tr(
                    'Registrieren Sie ein Kassenkonto, um die Schicht zu starten.',
                    'Register a cashier account to start your shift.',
                    'Đăng ký tài khoản thu ngân để bắt đầu ca làm việc.',
                  )
                : tr(
                    'Für Kasse, Restaurantleitung und Administratoren.',
                    'For Cashiers, Store Managers, and Administrators.',
                    'Dành cho Thu ngân, Quản lý cửa hàng và Quản trị viên.',
                  ),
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
              decoration: InputDecoration(
                labelText: tr('Vollständiger Name', 'Full Name', 'Họ và tên'),
                prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
              ),
              validator: (value) => (value == null || value.trim().length < 2)
                  ? tr(
                      'Bitte Namen eingeben (mind. 2 Zeichen)',
                      'Enter full name (at least 2 characters)',
                      'Nhập họ tên (ít nhất 2 ký tự)',
                    )
                  : null,
            ),
            const SizedBox(height: 14),
          ],
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: tr('E-Mail-Adresse', 'Email Address', 'Email đăng nhập'),
              prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (value) {
              final v = value?.trim() ?? '';
              return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                  ? null
                  : tr(
                      'Ungültige E-Mail-Adresse',
                      'Invalid email address',
                      'Email không hợp lệ',
                    );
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
              labelText: tr('Passwort', 'Password', 'Mật khẩu'),
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: showPassword
                    ? tr('Passwort verbergen', 'Hide password', 'Ẩn mật khẩu')
                    : tr('Passwort anzeigen', 'Show password', 'Hiện mật khẩu'),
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
                        ? tr(
                            'Passwort benötigt mind. 8 Zeichen',
                            'Password must be at least 8 characters',
                            'Mật khẩu cần tối thiểu 8 ký tự',
                          )
                        : tr(
                            'Bitte Passwort eingeben',
                            'Please enter your password',
                            'Vui lòng nhập mật khẩu',
                          )
                    : null,
          ),
          if (registering) ...<Widget>[
            const SizedBox(height: 14),
            TextFormField(
              controller: confirmPassword,
              obscureText: !showPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: tr(
                  'Passwort bestätigen',
                  'Confirm Password',
                  'Nhập lại mật khẩu',
                ),
                prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
              ),
              validator: (value) => value != password.text
                  ? tr(
                      'Passwörter stimmen nicht überein',
                      'Passwords do not match',
                      'Mật khẩu nhập lại chưa khớp',
                    )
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
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.pillAll,
                ),
              ),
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
                      registering
                          ? tr('Konto erstellen', 'Create Account', 'Tạo tài khoản')
                          : tr('Anmelden', 'Sign In', 'Đăng nhập'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              tr(
                'Mitarbeiterkonten werden vom Administrator vergeben.',
                'Staff accounts are issued by the store administrator.',
                'Tài khoản nhân sự do Quản trị viên cửa hàng cấp.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
              ),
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
                  padding: EdgeInsets.all(compact ? 16 : 28),
                  child: compact
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 430),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(26),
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
                            minHeight: 590,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppShadows.md,
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  Expanded(flex: 10, child: _brandPanel()),
                                  Expanded(
                                    flex: 10,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 38,
                                        vertical: 32,
                                      ),
                                      child: Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 380,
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
