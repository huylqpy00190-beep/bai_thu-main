import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';

class StoreSettingsPage extends StatefulWidget {
  const StoreSettingsPage({super.key});

  @override
  State<StoreSettingsPage> createState() => _StoreSettingsPageState();
}

class _StoreSettingsPageState extends State<StoreSettingsPage> {
  final GlobalKey<FormState> form = GlobalKey<FormState>();
  final Map<String, TextEditingController> fields =
      <String, TextEditingController>{};
  bool loading = true;
  bool saving = false;
  bool isOpen = true;

  static const List<String> _fieldKeys = <String>[
    'store_name',
    'address',
    'phone',
    'email',
    'tax_code',
    'currency',
    'receipt_footer',
  ];

  String _labelFor(String key) {
    switch (key) {
      case 'store_name':
        return tr(
          'Name des Restaurants / Geschäfts *',
          'Restaurant / Store Name *',
          'Tên nhà hàng / cửa hàng *',
        );
      case 'address':
        return tr('Geschäftsadresse', 'Business Address', 'Địa chỉ kinh doanh');
      case 'phone':
        return tr(
          'Telefonnummer / Hotline',
          'Phone / Hotline',
          'Số điện thoại / Hotline',
        );
      case 'email':
        return tr('Kontakt-E-Mail', 'Contact Email', 'Email liên hệ');
      case 'tax_code':
        return tr('Steuernummer / USt-IdNr.', 'Tax ID / VAT Number', 'Mã số thuế đơn vị');
      case 'currency':
        return tr('Währung *', 'Currency *', 'Đơn vị tiền tệ *');
      case 'receipt_footer':
        return tr(
          'Fußzeile auf dem Kassenbon',
          'Receipt Footer Message',
          'Lời cảm ơn ở cuối hóa đơn',
        );
      default:
        return key;
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final TextEditingController controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: Duration(seconds: isError ? 4 : 3),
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

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      final Map<dynamic, dynamic> data =
          await Api.get('/settings') as Map<dynamic, dynamic>;
      final rawOpen = '${data['is_open'] ?? '1'}'.trim().toLowerCase();
      isOpen = rawOpen != '0' && rawOpen != 'false' && rawOpen != 'closed';
      for (final String key in _fieldKeys) {
        final String rawVal = '${data[key] ?? ''}'.trim();
        final String textValue =
            key == 'currency' && rawVal.isEmpty ? 'EUR' : '${data[key] ?? ''}';
        if (fields.containsKey(key)) {
          fields[key]!.text = textValue;
        } else {
          fields[key] = TextEditingController(text: textValue);
        }
      }
    } catch (e) {
      isOpen = true;
      for (final String key in _fieldKeys) {
        fields.putIfAbsent(
          key,
          () => TextEditingController(text: key == 'currency' ? 'EUR' : ''),
        );
      }
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => loading = false);
  }

  String? validate(String key, String? input) {
    final String value = input?.trim() ?? '';
    if (key == 'store_name') {
      if (value.isEmpty) {
        return tr(
          'Bitte den Namen des Restaurants eingeben',
          'Please enter the store name',
          'Vui lòng nhập tên cửa hàng',
        );
      }
      if (value.length > 150) {
        return tr(
          'Name darf maximal 150 Zeichen lang sein',
          'Store name must be at most 150 characters',
          'Tên cửa hàng tối đa 150 ký tự',
        );
      }
    }
    if (key == 'email' &&
        value.isNotEmpty &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) {
      return tr(
        'Ungültiges E-Mail-Format (z. B. kontakt@restaurant.de)',
        'Invalid email format (e.g. contact@restaurant.com)',
        'Email chưa đúng định dạng (ví dụ: lienhe@nhahang.vn)',
      );
    }
    if (key == 'phone' && value.isNotEmpty) {
      final String digits = value.replaceAll(RegExp(r'\D'), '');
      if (digits.length < 8 ||
          digits.length > 15 ||
          !RegExp(r'^[+\d() .-]+$').hasMatch(value)) {
        return tr(
          'Bitte eine gültige Telefonnummer mit 8–15 Ziffern eingeben',
          'Enter a valid phone number with 8–15 digits',
          'Nhập số điện thoại gồm 8–15 chữ số',
        );
      }
    }
    if (key == 'tax_code' &&
        value.isNotEmpty &&
        !RegExp(r'^[A-Za-z0-9.-]{5,20}$').hasMatch(value)) {
      return tr(
        'Steuernummer muss 5–20 Zeichen (Buchstaben, Ziffern, . oder -) enthalten',
        'Tax ID must contain 5–20 alphanumeric characters, dots, or hyphens',
        'Mã số thuế gồm 5–20 ký tự chữ, số, dấu chấm hoặc gạch ngang',
      );
    }
    if (key == 'currency' && !RegExp(r'^[A-Za-z]{3}$').hasMatch(value)) {
      return tr(
        'Bitte 3-stelligen Währungscode eingeben, z. B. EUR',
        'Enter a 3-letter currency code, e.g. EUR',
        'Nhập mã tiền tệ gồm đúng 3 chữ cái, ví dụ: EUR',
      );
    }
    return null;
  }

  Future<void> save() async {
    if (!(form.currentState?.validate() ?? false)) return;
    setState(() => saving = true);
    try {
      await Api.put('/settings', <String, String>{
        for (final MapEntry<String, TextEditingController> entry
            in fields.entries)
          entry.key: entry.key == 'currency'
              ? entry.value.text.trim().toUpperCase()
              : entry.value.text.trim(),
        'is_open': isOpen ? '1' : '0',
      });
      _notify(
        tr(
          'Geschäftseinstellungen erfolgreich gespeichert!',
          'Store settings saved successfully!',
          'Đã lưu cấu hình thông tin cửa hàng thành công!',
        ),
      );
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => saving = false);
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.primarySoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppTheme.primary, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildField(
    String key, {
    required IconData icon,
    String? helper,
    int maxLines = 1,
    int? maxLength,
  }) {
    return TextFormField(
      controller: fields[key],
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: (_) => setState(() {}),
      validator: (String? value) => validate(key, value),
      decoration: InputDecoration(
        labelText: _labelFor(key),
        helperText: helper,
        prefixIcon: Icon(icon),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final bool isMobile = MediaQuery.sizeOf(context).width < 680;
    final String previewName =
        (fields['store_name']?.text.trim() ?? '').isEmpty
            ? "L'Âme & Lửa"
            : fields['store_name']!.text.trim();
    final String previewAddress = fields['address']?.text.trim() ?? '';
    final String previewPhone = fields['phone']?.text.trim() ?? '';
    final String previewFooter =
        (fields['receipt_footer']?.text.trim() ?? '').isEmpty
            ? tr(
                'Vielen Dank für Ihren Besuch und bis bald!',
                'Thank you for dining with us — see you soon!',
                'Cảm ơn Quý khách và hẹn gặp lại!',
              )
            : fields['receipt_footer']!.text.trim();

    final String phoneHelper = tr(
      'Reservierungs-Hotline (z. B. +49 30 12345678)',
      'Reservation hotline (e.g. +49 30 12345678)',
      'Số hotline hỗ trợ đặt bàn (ví dụ: 0901234567)',
    );
    final String emailHelper = tr(
      'Kontakt-E-Mail für Gästeanfragen (z. B. kontakt@lame-lua.de)',
      'Customer inquiry email (e.g. contact@lame-lua.de)',
      'Email nhận phản hồi khách hàng (ví dụ: cskh@quanan.vn)',
    );
    final String taxHelper = tr(
      'Steuernummer 5–20 Zeichen (optional)',
      'Tax ID 5–20 characters (optional)',
      'Mã số thuế 5–20 ký tự (bỏ trống nếu chưa đăng ký)',
    );
    final String currencyHelper = tr(
      '3-stelliger ISO-Währungscode, Standard: EUR',
      '3-letter ISO currency code, default: EUR',
      'Mã tiền tệ quốc tế 3 ký tự, mặc định: EUR',
    );

    return Padding(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          color: AppTheme.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              tr(
                                'Geschäftseinstellungen',
                                'Store Settings',
                                'Cấu hình Cửa hàng',
                              ),
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              tr(
                                'Markenprofil für Gäste-Website, Online-Speisekarte und Kassenbon synchronisieren.',
                                'Synchronize brand info across Customer Website, digital menu, and printed receipts.',
                                'Đồng bộ thông tin thương hiệu trên Cổng chào, Thực đơn khách hàng và Hóa đơn in.',
                              ),
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    OutlinedButton.icon(
                      onPressed: saving ? null : load,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(tr('Neu laden', 'Reload', 'Tải lại')),
                    ),
                    FilledButton.icon(
                      onPressed: saving ? null : save,
                      icon: const Icon(Icons.save_outlined, size: 19),
                      label: Text(
                        saving
                            ? tr('Speichert...', 'Saving...', 'Đang lưu...')
                            : tr('Speichern', 'Save Changes', 'Lưu thay đổi'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (saving) ...<Widget>[
              const SizedBox(height: 10),
              const LinearProgressIndicator(minHeight: 3),
            ],
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                children: <Widget>[
                  Card(
                    child: SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 8,
                      ),
                      secondary: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isOpen ? AppTheme.successBg : AppTheme.dangerBg,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          isOpen
                              ? Icons.meeting_room_outlined
                              : Icons.door_front_door_outlined,
                          color: isOpen ? AppTheme.success : AppTheme.danger,
                          size: 21,
                        ),
                      ),
                      title: Text(
                        isOpen
                            ? tr(
                                'Betriebsstatus: Geöffnet für Gäste & Bestellungen',
                                'Service Status: Open for Guests & Orders',
                                'Trạng thái phục vụ: Đang mở cửa đón khách',
                              )
                            : tr(
                                'Betriebsstatus: Online-Bestellungen pausiert',
                                'Service Status: Online Ordering Paused',
                                'Trạng thái phục vụ: Tạm nghỉ nhận đơn trực tuyến',
                              ),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        tr(
                          'Direkte Synchronisation mit der Gäste-Website und der Tischbestellung.',
                          'Syncs immediately to the Customer Website and table ordering menu.',
                          'Đồng bộ trực tiếp lên Cổng chào và chặn/mở nhận đơn từ Thực đơn tại bàn của khách.',
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      value: isOpen,
                      onChanged: saving
                          ? null
                          : (bool next) => setState(() => isOpen = next),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _sectionHeader(
                            icon: Icons.campaign_outlined,
                            title: tr(
                              '1. Markenprofil & Kontaktdaten',
                              '1. Brand Profile & Contact Details',
                              '1. Thông tin Thương hiệu & Liên hệ',
                            ),
                            description: tr(
                              'Restaurantname, Adresse und Hotline erscheinen auf der Gäste-Website sowie im Kopfbereich jedes Kassenbons.',
                              'Restaurant name, address, and hotline appear on the Customer Website and at the top of every receipt.',
                              'Tên quán, địa chỉ và số hotline sẽ hiển thị trực tiếp cho khách xem thực đơn trực tuyến cũng như phần đầu phiếu thanh toán.',
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildField(
                            'store_name',
                            icon: Icons.store_mall_directory_outlined,
                            helper: tr(
                              'Offizieller Name im gesamten System',
                              'Official name displayed across the entire system',
                              'Tên chính thức hiển thị trên toàn bộ hệ thống',
                            ),
                            maxLength: 150,
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (
                              BuildContext context,
                              BoxConstraints constraints,
                            ) {
                              if (constraints.maxWidth < 640) {
                                return Column(
                                  children: <Widget>[
                                    _buildField(
                                      'phone',
                                      icon: Icons.phone_in_talk_outlined,
                                      helper: phoneHelper,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildField(
                                      'email',
                                      icon: Icons.email_outlined,
                                      helper: emailHelper,
                                    ),
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    child: _buildField(
                                      'phone',
                                      icon: Icons.phone_in_talk_outlined,
                                      helper: phoneHelper,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildField(
                                      'email',
                                      icon: Icons.email_outlined,
                                      helper: emailHelper,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildField(
                            'address',
                            icon: Icons.location_on_outlined,
                            helper: tr(
                              'Vollständige Adresse für Kassenbons und Anfahrtsbeschreibung',
                              'Full street address for printed receipts and guest directions',
                              'Địa chỉ chi tiết để in lên hóa đơn và hướng dẫn khách tìm đường',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _sectionHeader(
                            icon: Icons.receipt_long_outlined,
                            title: tr(
                              '2. Steuern, Währung & Bon-Fußzeile',
                              '2. Tax, Currency & Receipt Footer',
                              '2. Thông tin Thuế, Tiền tệ & Chân trang Hóa đơn',
                            ),
                            description: tr(
                              'Steuernummer, 3-stelliger ISO-Währungscode (EUR) und Grußtext am Ende jedes Kassenbons.',
                              'Business tax number, 3-letter ISO currency code (EUR), and greeting printed at the bottom of receipts.',
                              'Thiết lập mã số thuế doanh nghiệp/hộ kinh doanh, mã tiền tệ chuẩn 3 chữ cái và lời chào in ở cuối mỗi tờ hóa đơn.',
                            ),
                          ),
                          const SizedBox(height: 20),
                          LayoutBuilder(
                            builder: (
                              BuildContext context,
                              BoxConstraints constraints,
                            ) {
                              if (constraints.maxWidth < 640) {
                                return Column(
                                  children: <Widget>[
                                    _buildField(
                                      'tax_code',
                                      icon: Icons.verified_outlined,
                                      helper: taxHelper,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildField(
                                      'currency',
                                      icon: Icons.euro_rounded,
                                      helper: currencyHelper,
                                    ),
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    child: _buildField(
                                      'tax_code',
                                      icon: Icons.verified_outlined,
                                      helper: taxHelper,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildField(
                                      'currency',
                                      icon: Icons.euro_rounded,
                                      helper: currencyHelper,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          _buildField(
                            'receipt_footer',
                            icon: Icons.favorite_border_rounded,
                            maxLines: 2,
                            helper: tr(
                              'Beispiel: Vielen Dank für Ihren Besuch! WLAN: LameLuaGuest',
                              'Example: Thank you for dining with us! Wi-Fi: LameLuaGuest',
                              'Ví dụ: Cảm ơn Quý khách và hẹn gặp lại! Wifi: NhaHang123',
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              children: <Widget>[
                                Text(
                                  tr(
                                    'VORSCHAU KASSENBON-LAYOUT',
                                    'RECEIPT HEADER & FOOTER PREVIEW',
                                    'XEM TRƯỚC MẪU HIỂN THỊ HÓA ĐƠN',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.7,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  previewName,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                if (previewAddress.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    previewAddress,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                                if (previewPhone.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Hotline: $previewPhone',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: Divider(height: 1),
                                ),
                                Text(
                                  previewFooter,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontStyle: FontStyle.italic,
                                    color: AppTheme.primaryDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Align(
                            alignment: isMobile
                                ? Alignment.center
                                : Alignment.centerRight,
                            child: SizedBox(
                              width: isMobile ? double.infinity : null,
                              height: isMobile ? 48 : null,
                              child: FilledButton.icon(
                                onPressed: saving ? null : save,
                                icon: const Icon(Icons.save_outlined, size: 19),
                                label: Text(
                                  saving
                                      ? tr(
                                          'Einstellungen werden gespeichert...',
                                          'Saving settings...',
                                          'Đang lưu cấu hình...',
                                        )
                                      : tr(
                                          'Einstellungen speichern',
                                          'Save Store Settings',
                                          'Lưu thay đổi cấu hình',
                                        ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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
}
