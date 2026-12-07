import 'package:flutter/material.dart';
import 'app_theme.dart';

class HappyHourHelper {
  static String formatPercent(Object? raw) {
    final p = double.tryParse('${raw ?? 0}') ?? 0;
    return p == p.roundToDouble() ? '${p.toInt()}' : p.toStringAsFixed(1);
  }

  static int? _parseTimeToSec(Object? raw, {bool inclusiveMinuteEnd = false}) {
    if (raw == null) return null;
    final s = '$raw'.trim();
    final m = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?').firstMatch(s);
    if (m == null) return null;
    final hh = int.parse(m.group(1)!);
    final mm = int.parse(m.group(2)!);
    final ssRaw = m.group(3);
    final ss = ssRaw == null ? 0 : int.parse(ssRaw);
    final total = hh * 3600 + mm * 60 + ss;
    if (inclusiveMinuteEnd && ss == 0) return total + 59;
    return total;
  }

  static String _shortTime(Object? raw) {
    final s = '${raw ?? ''}'.trim();
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
    if (m == null) return s;
    return '${m.group(1)!.padLeft(2, '0')}:${m.group(2)!}';
  }

  static Set<int> _parseDays(Object? raw) {
    final s = '${raw ?? ''}'.trim();
    if (s.isEmpty) return <int>{1, 2, 3, 4, 5, 6, 7};
    final out = <int>{};
    for (final tok in s.split(RegExp(r'[,;\s]+'))) {
      final d = int.tryParse(tok.trim());
      if (d != null && d >= 1 && d <= 7) out.add(d);
    }
    return out.isEmpty ? <int>{1, 2, 3, 4, 5, 6, 7} : out;
  }

  /// Đánh giá danh sách Giờ vàng phía POS client để hiển thị tức thì.
  static ({
    Map<String, dynamic>? active,
    List<Map<String, dynamic>> todayList,
  }) evaluateLocal(List<Map<String, dynamic>> happyHours) {
    final now = DateTime.now();
    final weekday = now.weekday;
    final nowSec = now.hour * 3600 + now.minute * 60 + now.second;

    Map<String, dynamic>? activeBest;
    double activeBestPct = 0;
    final todayList = <Map<String, dynamic>>[];

    for (final r in happyHours) {
      final activeRaw = r['is_active'];
      if (activeRaw == false ||
          activeRaw == 0 ||
          '$activeRaw'.toLowerCase() == 'false' ||
          '$activeRaw' == '0') {
        continue;
      }
      final pct = double.tryParse('${r['discount_percent'] ?? 0}') ?? 0;
      if (pct <= 0) continue;
      final days = _parseDays(r['weekdays']);
      if (!days.contains(weekday)) continue;

      final startSec = _parseTimeToSec(r['start_time']) ?? 0;
      final endSec =
          _parseTimeToSec(r['end_time'], inclusiveMinuteEnd: true) ?? 86399;
      final isNow = startSec <= endSec
          ? (nowSec >= startSec && nowSec <= endSec)
          : (nowSec >= startSec || nowSec <= endSec);
      final status = isNow
          ? 'ACTIVE'
          : (nowSec < startSec ? 'UPCOMING' : 'ENDED');

      final rawProdIds = r['product_ids'];
      final prodIds = <int>[
        if (rawProdIds is List)
          for (final pid in rawProdIds)
            if (int.tryParse('$pid') != null) int.parse('$pid'),
      ];

      final mapped = <String, dynamic>{
        'id': r['id'] ?? r['happy_hour_id'],
        'name': '${r['name'] ?? 'Giờ vàng'}',
        'start_label': _shortTime(r['start_time']),
        'end_label': _shortTime(r['end_time']),
        'discount_percent': pct,
        'status': status,
        'product_ids': prodIds,
      };
      todayList.add(mapped);
      if (isNow && pct > activeBestPct) {
        activeBestPct = pct;
        activeBest = mapped;
      }
    }

    return (active: activeBest, todayList: todayList);
  }

  static bool appliesToProduct(
    Map<String, dynamic>? activeHappyHour,
    int productId,
  ) {
    if (activeHappyHour == null || productId <= 0) return false;
    final rawIds = activeHappyHour['product_ids'];
    if (rawIds is! List || rawIds.isEmpty) {
      return true;
    }
    for (final raw in rawIds) {
      if (int.tryParse('$raw') == productId) return true;
    }
    return false;
  }

  static double applyDiscount(double basePrice, double? percent) {
    final pct = (percent ?? 0).clamp(0.0, 100.0);
    if (pct <= 0) return basePrice;
    return double.parse((basePrice * (1.0 - pct / 100.0)).toStringAsFixed(2));
  }
}

class HappyHourBanner extends StatelessWidget {
  final Map<String, dynamic>? activeHappyHour;
  final List<Map<String, dynamic>> todayHappyHours;

  const HappyHourBanner({
    super.key,
    required this.activeHappyHour,
    this.todayHappyHours = const <Map<String, dynamic>>[],
  });

  @override
  Widget build(BuildContext context) {
    if (activeHappyHour != null) {
      final hh = activeHappyHour!;
      final name = '${hh['name'] ?? 'Giờ vàng'}'.trim();
      final pctText = HappyHourHelper.formatPercent(hh['discount_percent']);
      final start = '${hh['start_label'] ?? ''}'.trim();
      final end = '${hh['end_label'] ?? ''}'.trim();
      final timeWindow = (start.isNotEmpty && end.isNotEmpty)
          ? '$start – $end'
          : '';

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: <Color>[Color(0xFF065F46), Color(0xFF059669)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppShadows.sm,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: Color(0xFFFDE68A),
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'GIỜ VÀNG ĐANG DIỄN RA: $name • Giảm -$pctText%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${timeWindow.isNotEmpty ? 'Khung giờ $timeWindow • ' : ''}Giá các món đã được giảm trực tiếp trên thực đơn',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 11.8,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (todayHappyHours.isEmpty) {
      return const SizedBox.shrink();
    }

    final upcoming = todayHappyHours
        .where((e) => '${e['status'] ?? ''}' == 'UPCOMING')
        .toList();
    final ref = upcoming.isNotEmpty ? upcoming.first : todayHappyHours.first;
    final isUpcoming = '${ref['status'] ?? ''}' == 'UPCOMING';
    final name = '${ref['name'] ?? 'Giờ vàng'}'.trim();
    final pctText = HappyHourHelper.formatPercent(ref['discount_percent']);
    final start = '${ref['start_label'] ?? ''}'.trim();
    final end = '${ref['end_label'] ?? ''}'.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: isUpcoming ? AppColors.warningBg : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUpcoming
              ? AppColors.warning.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.schedule_rounded,
            size: 18,
            color: isUpcoming ? AppColors.warning : AppColors.textSecondary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              isUpcoming
                  ? 'Giờ vàng sắp diễn ra hôm nay: "$name" ($start – $end • Giảm $pctText%)'
                  : 'Khung Giờ vàng hôm nay "$name" ($start – $end • Giảm $pctText%) đã qua giờ áp dụng',
              style: TextStyle(
                color: isUpcoming
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
