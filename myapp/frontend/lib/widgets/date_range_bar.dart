import 'package:flutter/material.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import 'common/app_filter_picker.dart';

class DateRangeBar extends StatelessWidget {
  final DateTimeRange range;
  final ValueChanged<DateTimeRange> onChanged;

  const DateRangeBar({
    super.key,
    required this.range,
    required this.onChanged,
  });

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _matches(DateTimeRange target) =>
      _sameDay(range.start, target.start) && _sameDay(range.end, target.end);

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final now = _dayOnly(DateTime.now());
    final todayRange = DateTimeRange(start: now, end: now);
    final weekRange = DateTimeRange(
      start: now.subtract(const Duration(days: 6)),
      end: now,
    );
    final monthRange = DateTimeRange(
      start: DateTime(now.year, now.month, 1),
      end: now,
    );

    final String activePreset = _matches(todayRange)
        ? 'TODAY'
        : _matches(weekRange)
            ? 'WEEK'
            : _matches(monthRange)
                ? 'MONTH'
                : 'CUSTOM';
    final isCustom = activePreset == 'CUSTOM';

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        AppFilterPicker<String>(
          title: tr('Zeitraum wählen', 'Select period', 'Chọn khoảng thời gian'),
          prefixLabel: tr('Zeitraum', 'Period', 'Kỳ xem'),
          icon: Icons.schedule_rounded,
          fullWidthMobile: false,
          value: activePreset,
          options: <AppFilterOption<String>>[
            AppFilterOption<String>(
              value: 'TODAY',
              label: tr('Heute', 'Today', 'Hôm nay'),
            ),
            AppFilterOption<String>(
              value: 'WEEK',
              label: tr('Letzte 7 Tage', 'Last 7 Days', '7 ngày qua'),
            ),
            AppFilterOption<String>(
              value: 'MONTH',
              label: tr('Dieser Monat', 'This Month', 'Tháng này'),
            ),
            if (isCustom)
              AppFilterOption<String>(
                value: 'CUSTOM',
                label: tr('Benutzerdefiniert', 'Custom', 'Tùy chỉnh'),
              ),
          ],
          onChanged: (String next) {
            if (next == 'TODAY') onChanged(todayRange);
            if (next == 'WEEK') onChanged(weekRange);
            if (next == 'MONTH') onChanged(monthRange);
          },
        ),
        OutlinedButton.icon(
          icon: Icon(
            Icons.date_range_rounded,
            size: 18,
            color: isCustom ? AppColors.primaryDark : AppColors.textPrimary,
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor:
                isCustom ? AppColors.primarySoft : AppColors.surface,
            side: BorderSide(
              color: isCustom ? AppColors.primary : AppColors.border,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            minimumSize: const Size(0, AppSpacing.minTouchTarget),
            shape: const RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll,
            ),
          ),
          label: Text(
            '${_fmt(range.start)} – ${_fmt(range.end)}',
            style: TextStyle(
              color: isCustom ? AppColors.primaryDark : AppColors.textPrimary,
              fontWeight: isCustom ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13,
            ),
          ),
          onPressed: () async {
            final picked = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
              initialDateRange: range,
              helpText: tr(
                'Zeitraum für Bericht wählen',
                'Select report date range',
                'Chọn khoảng ngày xem báo cáo',
              ),
              saveText: tr('Übernehmen', 'Apply', 'Áp dụng'),
            );
            if (picked != null) onChanged(picked);
          },
        ),
      ],
    );
  }
}
