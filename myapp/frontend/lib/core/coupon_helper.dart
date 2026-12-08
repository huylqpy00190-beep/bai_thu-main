import 'dart:math';
import 'package:flutter/material.dart';
import 'app_i18n.dart';
import 'app_theme.dart';
import 'format.dart';

class CouponHelper {
  static String codeOf(Map<String, dynamic> c) =>
      '${c['code'] ?? ''}'.trim().toUpperCase();

  static double minOrderOf(Map<String, dynamic> c) =>
      double.tryParse('${c['min_order'] ?? 0}') ?? 0;

  static double valueOf(Map<String, dynamic> c) =>
      double.tryParse('${c['discount_value'] ?? 0}') ?? 0;

  static bool isPercent(Map<String, dynamic> c) =>
      '${c['discount_type'] ?? ''}'.trim().toUpperCase() == 'PERCENT';

  static String? formatDateClean(Object? raw) {
    if (raw == null) return null;
    final s = '$raw'.trim();
    if (s.isEmpty) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(s);
    if (m != null) {
      return '${m.group(3)}/${m.group(2)}/${m.group(1)}';
    }
    return s;
  }

  static String? extractIsoDatePrefix(Object? raw) {
    if (raw == null) return null;
    final m = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch('$raw'.trim());
    return m?.group(1);
  }

  static bool isAvailableNow(Map<String, dynamic> c) {
    final code = codeOf(c);
    if (code.isEmpty) return false;
    final activeRaw = c['is_active'];
    if (activeRaw == false ||
        activeRaw == 0 ||
        '$activeRaw'.toLowerCase() == 'false' ||
        '$activeRaw' == '0') {
      return false;
    }
    final maxUses = int.tryParse('${c['max_uses'] ?? 0}') ?? 0;
    final usedCount = int.tryParse('${c['used_count'] ?? 0}') ?? 0;
    if (maxUses > 0 && usedCount >= maxUses) {
      return false;
    }
    final now = DateTime.now();
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final startIso = extractIsoDatePrefix(c['start_date']);
    if (startIso != null && startIso.compareTo(todayIso) > 0) {
      return false;
    }
    final endIso = extractIsoDatePrefix(c['end_date']);
    if (endIso != null && endIso.compareTo(todayIso) < 0) {
      return false;
    }
    return true;
  }

  static List<Map<String, dynamic>> filterAvailable(
    List<Map<String, dynamic>> rawList,
  ) {
    return rawList.where(isAvailableNow).toList();
  }

  static Map<String, dynamic>? findByCode(
    List<Map<String, dynamic>> coupons,
    String? code,
  ) {
    final clean = (code ?? '').trim().toUpperCase();
    if (clean.isEmpty) return null;
    for (final c in coupons) {
      if (codeOf(c) == clean) return c;
    }
    return null;
  }

  static String shortBenefitLabel(Map<String, dynamic> c) {
    final val = valueOf(c);
    if (isPercent(c)) {
      final numText = val == val.roundToDouble()
          ? '${val.toInt()}'
          : val.toStringAsFixed(1);
      return '-$numText%';
    }
    return '-${formatMoney(val)}';
  }

  static double calculateDiscount(
    Map<String, dynamic>? coupon,
    double grossAmount,
  ) {
    if (coupon == null || grossAmount <= 0) return 0;
    final minOrd = minOrderOf(coupon);
    if (minOrd > 0 && grossAmount + 0.001 < minOrd) return 0;
    final val = valueOf(coupon);
    if (val <= 0) return 0;
    if (isPercent(coupon)) {
      return double.parse(
        (grossAmount * (val.clamp(0.0, 100.0) / 100.0)).toStringAsFixed(2),
      );
    }
    return min(val, grossAmount);
  }
}

Future<String?> showCouponPickerDialog(
  BuildContext context, {
  required List<Map<String, dynamic>> availableCoupons,
  required double currentGrossAmount,
  String? currentCode,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CouponPickerDialog(
      availableCoupons: CouponHelper.filterAvailable(availableCoupons),
      currentGrossAmount: currentGrossAmount,
      currentCode: currentCode,
    ),
  );
}

class _CouponPickerDialog extends StatefulWidget {
  final List<Map<String, dynamic>> availableCoupons;
  final double currentGrossAmount;
  final String? currentCode;

  const _CouponPickerDialog({
    required this.availableCoupons,
    required this.currentGrossAmount,
    this.currentCode,
  });

  @override
  State<_CouponPickerDialog> createState() => _CouponPickerDialogState();
}

class _CouponPickerDialogState extends State<_CouponPickerDialog> {
  late final TextEditingController _codeCtrl;
  String? _localHint;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.currentCode ?? '');
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _applyTypedCode() {
    final typed = _codeCtrl.text.trim().toUpperCase();
    if (typed.isEmpty) {
      Navigator.of(context).pop('');
      return;
    }
    final matched = CouponHelper.findByCode(widget.availableCoupons, typed);
    if (matched != null) {
      final minOrd = CouponHelper.minOrderOf(matched);
      if (widget.currentGrossAmount > 0 &&
          minOrd > 0 &&
          widget.currentGrossAmount + 0.001 < minOrd) {
        setState(() {
          _localHint =
              'Mã "$typed" yêu cầu đơn tối thiểu ${formatMoney(minOrd)}.';
        });
        return;
      }
    }
    Navigator.of(context).pop(typed);
  }

  @override
  Widget build(BuildContext context) {
    final coupons = widget.availableCoupons;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 580),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.local_offer_rounded,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Chọn hoặc nhập Mã giảm giá',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Chạm chọn nhanh mã ưu đãi bên dưới hoặc nhập mã',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Nhập mã ưu đãi',
                        hintText: 'Ví dụ: KHAITRUONG20',
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _applyTypedCode(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _applyTypedCode,
                      child: const Text('Áp dụng'),
                    ),
                  ),
                ],
              ),
              if (_localHint != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  _localHint!,
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Mã ưu đãi đang mở tại quán',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              if (coupons.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Hiện chưa có mã giảm giá công khai nào đang mở.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: coupons.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final c = coupons[idx];
                      final code = CouponHelper.codeOf(c);
                      final minOrd = CouponHelper.minOrderOf(c);
                      final eligible = widget.currentGrossAmount <= 0 ||
                          minOrd <= 0 ||
                          widget.currentGrossAmount + 0.001 >= minOrd;
                      final isSelected =
                          (widget.currentCode ?? '').trim().toUpperCase() ==
                          code;
                      final exp = CouponHelper.formatDateClean(c['end_date']);

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: !eligible
                            ? () {
                                setState(() {
                                  _localHint =
                                      'Cần đơn từ ${formatMoney(minOrd)} để dùng mã "$code".';
                                });
                              }
                            : () => Navigator.of(context).pop(code),
                        child: Opacity(
                          opacity: eligible ? 1.0 : 0.6,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primarySoft
                                  : AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Text(
                                    code,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'Giảm ${CouponHelper.shortBenefitLabel(c).substring(1)}',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${minOrd > 0 ? 'Đơn tối thiểu ${formatMoney(minOrd)}' : 'Áp dụng mọi đơn hàng'}${exp != null ? ' • HSD: $exp' : ''}',
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isSelected ? 'Đang chọn' : 'Chọn',
                                  style: TextStyle(
                                    color: eligible
                                        ? AppColors.primaryDark
                                        : AppColors.textMuted,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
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
              if ((widget.currentCode ?? '').trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(''),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 17),
                    label: const Text('Bỏ mã giảm giá'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class CouponSelectorCard extends StatelessWidget {
  final List<Map<String, dynamic>> availableCoupons;
  final String? selectedCode;
  final double grossAmount;
  final ValueChanged<String?> onSelectCode;

  const CouponSelectorCard({
    super.key,
    required this.availableCoupons,
    required this.selectedCode,
    required this.grossAmount,
    required this.onSelectCode,
  });

  @override
  Widget build(BuildContext context) {
    final validList = CouponHelper.filterAvailable(availableCoupons);
    final cleanSelected = (selectedCode ?? '').trim().toUpperCase();
    final matched = CouponHelper.findByCode(validList, cleanSelected);
    final discount = CouponHelper.calculateDiscount(matched, grossAmount);
    final minOrd = matched == null ? 0.0 : CouponHelper.minOrderOf(matched);
    final underMin =
        matched != null && grossAmount > 0 && grossAmount + 0.001 < minOrd;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            final picked = await showCouponPickerDialog(
              context,
              availableCoupons: validList,
              currentGrossAmount: grossAmount,
              currentCode: cleanSelected.isEmpty ? null : cleanSelected,
            );
            if (picked == null) return;
            onSelectCode(picked.trim().isEmpty ? null : picked.trim());
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cleanSelected.isNotEmpty
                  ? (underMin ? AppColors.warningBg : AppColors.primarySoft)
                  : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: cleanSelected.isNotEmpty
                    ? (underMin ? AppColors.warning : AppColors.primary)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.local_offer_outlined,
                  size: 18,
                  color: cleanSelected.isNotEmpty
                      ? (underMin ? AppColors.warning : AppColors.primaryDark)
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        cleanSelected.isEmpty
                            ? (validList.isNotEmpty
                                  ? tr(
                                      'Gutschein wählen (${validList.length} verfügbar)',
                                      'Select promo code (${validList.length} available)',
                                      'Chọn mã giảm giá (${validList.length} mã sẵn có)',
                                    )
                                  : tr(
                                      'Gutscheincode eingeben',
                                      'Enter promo code',
                                      'Nhập mã giảm giá',
                                    ))
                            : tr(
                                'Gutschein: $cleanSelected',
                                'Promo code: $cleanSelected',
                                'Mã ưu đãi: $cleanSelected',
                              ),
                        style: TextStyle(
                          color: cleanSelected.isNotEmpty
                              ? AppColors.textPrimary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      if (cleanSelected.isNotEmpty)
                        Text(
                          underMin
                              ? tr(
                                  'Mindestbestellwert ${formatMoney(minOrd)} erforderlich',
                                  'Minimum order ${formatMoney(minOrd)} required',
                                  'Đơn tối thiểu ${formatMoney(minOrd)} để được giảm',
                                )
                              : (discount > 0
                                    ? tr(
                                        'Ersparnis ${formatMoney(discount)}',
                                        'Saved ${formatMoney(discount)}',
                                        'Được giảm ${formatMoney(discount)}',
                                      )
                                    : (matched != null
                                          ? tr(
                                              'Rabatt ${CouponHelper.shortBenefitLabel(matched)}',
                                              'Benefit ${CouponHelper.shortBenefitLabel(matched)}',
                                              'Mức ưu đãi ${CouponHelper.shortBenefitLabel(matched)}',
                                            )
                                          : tr(
                                              'Wird beim Absenden geprüft',
                                              'Will be verified on submit',
                                              'Sẽ kiểm tra khi gửi đơn',
                                            ))),
                          style: TextStyle(
                            color: underMin
                                ? AppColors.warning
                                : AppColors.primaryDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (cleanSelected.isNotEmpty)
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => onSelectCode(null),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
        if (cleanSelected.isEmpty && validList.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final c in validList.take(4))
                Builder(
                  builder: (_) {
                    final code = CouponHelper.codeOf(c);
                    final cMin = CouponHelper.minOrderOf(c);
                    final canApply =
                        grossAmount <= 0 || cMin <= 0 || grossAmount >= cMin;
                    return ActionChip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        Icons.sell_outlined,
                        size: 14,
                        color: canApply
                            ? AppColors.primaryDark
                            : AppColors.textMuted,
                      ),
                      backgroundColor: canApply
                          ? AppColors.primarySoft
                          : AppColors.surfaceAlt,
                      side: BorderSide(
                        color: canApply
                            ? AppColors.primary.withValues(alpha: 0.35)
                            : AppColors.border,
                      ),
                      label: Text(
                        tr(
                          'Code $code (${CouponHelper.shortBenefitLabel(c)})',
                          'Code $code (${CouponHelper.shortBenefitLabel(c)})',
                          'Mã $code (${CouponHelper.shortBenefitLabel(c)})',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: canApply
                              ? AppColors.primaryDark
                              : AppColors.textMuted,
                        ),
                      ),
                      onPressed: () => onSelectCode(code),
                    );
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}
