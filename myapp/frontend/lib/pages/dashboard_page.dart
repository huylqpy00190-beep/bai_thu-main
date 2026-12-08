import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../widgets/common/app_ui.dart';
import '../widgets/date_range_bar.dart';
import '../widgets/kpi_card.dart';

class DashboardSnapshot {
  final Map<String, dynamic> summary;
  final int? totalProducts;
  final int? activeProducts;
  final int? totalTables;
  final int? occupiedTables;
  final Map<int, String> tableNames;
  final List<Map<String, dynamic>>? recentOrders;

  const DashboardSnapshot({
    required this.summary,
    this.totalProducts,
    this.activeProducts,
    this.totalTables,
    this.occupiedTables,
    this.tableNames = const <int, String>{},
    this.recentOrders,
  });
}

typedef DashboardLoader = Future<DashboardSnapshot> Function(
  DateTimeRange range,
);

class DashboardPage extends StatefulWidget {
  final DashboardLoader? loader;

  const DashboardPage({super.key, this.loader});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DateTimeRange range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 6)),
    end: DateTime.now(),
  );
  DashboardSnapshot? snapshot;
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _formatDayVi(String raw) {
    final clean = raw.split('T').first.trim();
    final parts = clean.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    }
    return clean;
  }

  String _formatShortDateTime(String raw) {
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed != null) {
      final local = parsed.toLocal();
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      final dd = local.day.toString().padLeft(2, '0');
      final mo = local.month.toString().padLeft(2, '0');
      return '$hh:$mm · $dd/$mo';
    }
    return _formatDayVi(raw);
  }

  String _formatCompactMoney(double value) {
    if (value <= 0) return '0 €';
    if (value >= 1000000) {
      final v = value / 1000000;
      return '${v.toStringAsFixed(v >= 10 ? 0 : 1)}M €';
    }
    if (value >= 1000) {
      final v = value / 1000;
      return '${v.toStringAsFixed(v >= 10 ? 0 : 1)}k €';
    }
    return '${value.toStringAsFixed(0)} €';
  }

  bool _isTruthy(dynamic value) =>
      value == true || value == 1 || '$value' == '1' || '$value' == 'true';

  Future<dynamic> _safeGet(String path) async {
    try {
      return await Api.get(path);
    } catch (_) {
      return null;
    }
  }

  Future<DashboardSnapshot> _defaultLoad(DateTimeRange targetRange) async {
    final from = _iso(targetRange.start);
    final to = _iso(targetRange.end);

    final summaryFuture = Api.get('/dashboard/summary?from=$from&to=$to');
    final productsFuture = _safeGet('/products?limit=1000');
    final tablesFuture = _safeGet('/tables?limit=500');
    final ordersFuture = _safeGet('/reports/orders?from=$from&to=$to');

    final summaryRaw = await summaryFuture as Map<String, dynamic>;
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      productsFuture,
      tablesFuture,
      ordersFuture,
    ]);

    int? totalProducts;
    int? activeProducts;
    final productsRaw = results[0];
    if (productsRaw is List) {
      totalProducts = productsRaw.length;
      activeProducts = productsRaw.where((dynamic item) {
        if (item is Map) {
          final rawAvailable = item.containsKey('is_available')
              ? item['is_available']
              : item['is_active'];
          final available = rawAvailable == null || _isTruthy(rawAvailable);
          final rawStock = item['available_stock'] ?? item['stock_quantity'];
          final inStock =
              rawStock == null || (double.tryParse('$rawStock') ?? 1) > 0;
          return available && inStock;
        }
        return false;
      }).length;
    }

    int? totalTables;
    int? occupiedTables;
    final tableNames = <int, String>{};
    final tablesRaw = results[1];
    if (tablesRaw is List) {
      totalTables = tablesRaw.length;
      var occupied = 0;
      for (final item in tablesRaw) {
        if (item is Map) {
          final status = '${item['status'] ?? ''}'.toUpperCase();
          if (status == 'OCCUPIED') occupied++;
          final id = int.tryParse('${item['table_id'] ?? item['id'] ?? ''}');
          final name = '${item['table_name'] ?? ''}'.trim();
          if (id != null && name.isNotEmpty) {
            tableNames[id] = name;
          }
        }
      }
      occupiedTables = occupied;
    }

    List<Map<String, dynamic>>? recentOrders;
    final ordersRaw = results[2];
    if (ordersRaw is List) {
      recentOrders = ordersRaw
          .whereType<Map>()
          .take(6)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    return DashboardSnapshot(
      summary: summaryRaw,
      totalProducts: totalProducts,
      activeProducts: activeProducts,
      totalTables: totalTables,
      occupiedTables: occupiedTables,
      tableNames: tableNames,
      recentOrders: recentOrders,
    );
  }

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      final result = widget.loader != null
          ? await widget.loader!(range)
          : await _defaultLoad(range);
      snapshot = result;
      error = null;
    } catch (e) {
      error = '$e';
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final snap = snapshot;
    final d = snap?.summary;
    final daily = (d?['daily'] as List?) ?? const <dynamic>[];
    final top = (d?['top'] as List?) ?? const <dynamic>[];
    final spots = <FlSpot>[
      for (var i = 0; i < daily.length; i++)
        FlSpot(i.toDouble(), double.tryParse('${daily[i]['revenue']}') ?? 0),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final isMobile = AppBreakpoints.isMobileWidth(width);
        final narrow = width < 920;
        final pad = AppSpacing.pagePaddingFor(width).left;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              pad,
              isMobile ? AppSpacing.md : pad,
              pad,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppPageHeader(
                  title: td('Tổng quan kinh doanh'),
                  subtitle: tr(
                    'Umsatz (€), Bestellungen, Tischauslastung und Bestseller in Echtzeit verfolgen',
                    'Track revenue (€), orders, active tables, and best-selling items in real time',
                    'Theo dõi doanh thu, đơn hàng, bàn phục vụ và món bán chạy theo thời gian thực',
                  ),
                  icon: Icons.dashboard_rounded,
                  hideTitleOnMobile: true,
                ),
                const SizedBox(height: AppSpacing.md),
                _filterBar(isMobile: isMobile),
                const SizedBox(height: AppSpacing.md),
                if (loading && d != null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: ClipRRect(
                      borderRadius: AppRadius.pillAll,
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                  ),
                if (error != null && d == null)
                  AppErrorState(
                    message: error!,
                    onRetry: load,
                  )
                else if (loading && d == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                    child: AppLoading(
                      message: 'Đang tải dữ liệu tổng quan...',
                    ),
                  )
                else if (d != null) ...<Widget>[
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: AppErrorState(
                        message: error!,
                        onRetry: load,
                        compact: true,
                      ),
                    ),
                  _heroRevenueCard(d, isMobile: isMobile),
                  const SizedBox(height: AppSpacing.md),
                  _kpiGrid(
                    snap!,
                    availableWidth: width - pad * 2,
                    isMobile: isMobile,
                  ),
                  const SizedBox(height: AppSpacing.md + 2),
                  if (narrow) ...<Widget>[
                    _chartCard(spots, daily, compact: true),
                    const SizedBox(height: AppSpacing.md),
                    _topItemsCard(top, compact: true),
                    if (snap.recentOrders != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      _recentActivityCard(
                        snap.recentOrders!,
                        snap.tableNames,
                        compact: true,
                      ),
                    ],
                  ] else ...<Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          flex: 3,
                          child: _chartCard(spots, daily, compact: false),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: _topItemsCard(top, compact: false),
                        ),
                      ],
                    ),
                    if (snap.recentOrders != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.md),
                      _recentActivityCard(
                        snap.recentOrders!,
                        snap.tableNames,
                        compact: false,
                      ),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.md),
                  _dailyBreakdownCard(daily, compact: isMobile),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filterBar({required bool isMobile}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
        boxShadow: AppShadows.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm + 2,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          DateRangeBar(
            range: range,
            onChanged: (v) {
              range = v;
              load();
            },
          ),
          AppSecondaryButton(
            label: td('Làm mới'),
            icon: Icons.refresh_rounded,
            minHeight: AppSpacing.minTouchTarget,
            onPressed: loading ? null : load,
          ),
        ],
      ),
    );
  }

  Widget _heroRevenueCard(
    Map<String, dynamic> d, {
    required bool isMobile,
  }) {
    final ordersCount = '${d['orders'] ?? 0}';
    final avgOrder = formatMoney(d['average_order']);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? AppSpacing.lg : AppSpacing.xl + 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[
            Color(0xFF064E3B),
            Color(0xFF047857),
            Color(0xFF059669),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.xlAll,
        boxShadow: AppShadows.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: isMobile ? 44 : 48,
                height: isMobile ? 44 : 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: AppRadius.mdAll,
                ),
                child: const Icon(
                  Icons.payments_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tr('Nettoumsatz', 'Net Revenue', 'Doanh thu thuần'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        'Summe abgeschlossener Rechnungen im Zeitraum',
                        'Total completed invoices in selected period',
                        'Tổng hóa đơn đã hoàn tất trong kỳ',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md + 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(d['revenue']),
              maxLines: 1,
              style: TextStyle(
                color: Colors.white,
                fontSize: isMobile ? 29 : 35,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md + 2),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs + 2,
            children: <Widget>[
              AppStatusChip(
                label: tr(
                  '$ordersCount bezahlte Rechnungen',
                  '$ordersCount completed orders',
                  '$ordersCount đơn hoàn tất',
                ),
                icon: Icons.receipt_long_rounded,
                color: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.16),
              ),
              AppStatusChip(
                label: tr(
                  'Ø $avgOrder / Bon',
                  'Avg $avgOrder / order',
                  'TB $avgOrder / đơn',
                ),
                icon: Icons.trending_up_rounded,
                color: const Color(0xFFA7F3D0),
                backgroundColor: Colors.white.withValues(alpha: 0.16),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpiGrid(
    DashboardSnapshot snap, {
    required double availableWidth,
    required bool isMobile,
  }) {
    final d = snap.summary;
    final cards = <Widget>[
      KpiCard(
        title: tr('Abgeschlossene Bons', 'Completed Orders', 'Đơn hoàn tất'),
        value: '${d['orders'] ?? 0}',
        icon: Icons.receipt_long_outlined,
        color: AppColors.primary,
        caption: tr('Bezahlte Rechnungen', 'Paid invoices', 'Hóa đơn đã thu tiền'),
        compact: isMobile,
      ),
      if (snap.totalTables != null && snap.occupiedTables != null)
        KpiCard(
          title: tr('Belegte Tische', 'Occupied Tables', 'Bàn đang dùng'),
          value: '${snap.occupiedTables}/${snap.totalTables}',
          icon: Icons.table_restaurant_outlined,
          color: AppColors.tableOccupied,
          caption: tr(
            '${math.max(0, snap.totalTables! - snap.occupiedTables!)} Tische frei',
            '${math.max(0, snap.totalTables! - snap.occupiedTables!)} tables free',
            '${math.max(0, snap.totalTables! - snap.occupiedTables!)} bàn đang trống',
          ),
          compact: isMobile,
        ),
      if (snap.totalProducts != null)
        KpiCard(
          title: tr('Speisen & Artikel', 'Menu Items', 'Sản phẩm'),
          value: '${snap.activeProducts ?? snap.totalProducts}',
          icon: Icons.restaurant_menu_outlined,
          color: AppColors.info,
          caption: tr(
            'Von insgesamt ${snap.totalProducts} Artikeln',
            'Out of ${snap.totalProducts} total items',
            'Trên tổng ${snap.totalProducts} món',
          ),
          compact: isMobile,
        ),
      KpiCard(
        title: tr('Gäste & Kunden', 'Customers', 'Khách hàng'),
        value: '${d['customers'] ?? 0}',
        icon: Icons.people_outline_rounded,
        color: AppColors.tableReserved,
        caption: tr('Im System gespeichert', 'Saved in system', 'Lưu trên hệ thống'),
        compact: isMobile,
      ),
    ];

    final spacing = isMobile ? AppSpacing.sm + 2 : AppSpacing.md - 2;
    final cols = availableWidth >= 1040
        ? math.min(4, cards.length)
        : availableWidth >= 320
            ? 2
            : 1;
    final itemWidth = math.max(
      140.0,
      (availableWidth - (cols - 1) * spacing) / cols,
    );

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: cards
          .map((card) => SizedBox(width: itemWidth, child: card))
          .toList(),
    );
  }

  Widget _chartCard(
    List<FlSpot> spots,
    List<dynamic> daily, {
    required bool compact,
  }) {
    final maxYVal = spots.isEmpty
        ? 0.0
        : spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final chartMaxY = maxYVal <= 0 ? 100.0 : maxYVal * 1.18;
    final xInterval = daily.length > 10
        ? 3.0
        : daily.length > 6
            ? 2.0
            : 1.0;

    return SizedBox(
      height: compact ? 308 : 372,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg - 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _sectionHeader(
                icon: Icons.show_chart_rounded,
                iconColor: AppColors.primaryDark,
                iconBg: AppColors.primarySoft,
                title: tr('Täglicher Umsatzverlauf', 'Daily Revenue Trend', 'Biểu đồ doanh thu theo ngày'),
                subtitle: tr(
                  'Umsatzentwicklung abgeschlossener Bestellungen (€)',
                  'Revenue trend of completed orders (€)',
                  'Xu hướng doanh thu các đơn hoàn tất trong kỳ',
                ),
              ),
              const SizedBox(height: AppSpacing.lg - 4),
              Expanded(
                child: spots.isEmpty
                    ? const AppEmptyState(
                        icon: Icons.query_stats_rounded,
                        title: 'Chưa có dữ liệu doanh thu',
                        subtitle:
                            'Không có đơn hoàn tất trong khoảng thời gian đã chọn.',
                      )
                    : LineChart(
                        LineChartData(
                          minY: 0,
                          maxY: chartMaxY,
                          minX: spots.length == 1 ? -0.5 : 0,
                          maxX: spots.length == 1
                              ? 0.5
                              : (spots.length - 1).toDouble(),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: chartMaxY / 4,
                            getDrawingHorizontalLine: (_) => const FlLine(
                              color: AppColors.border,
                              strokeWidth: 1,
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipItems: (touchedSpots) =>
                                  touchedSpots.map((s) {
                                final idx = s.x.round();
                                final dayStr = idx >= 0 && idx < daily.length
                                    ? '${_formatDayVi('${daily[idx]['day']}')}\n'
                                    : '';
                                return LineTooltipItem(
                                  '$dayStr${formatMoney(s.y)}',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: compact ? 42 : 48,
                                interval: chartMaxY / 4,
                                getTitlesWidget: (v, meta) {
                                  if (v == meta.max) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      _formatCompactMoney(v),
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: xInterval,
                                getTitlesWidget: (v, _) {
                                  if (v != v.roundToDouble()) {
                                    return const SizedBox.shrink();
                                  }
                                  final i = v.toInt();
                                  if (i < 0 || i >= daily.length) {
                                    return const SizedBox.shrink();
                                  }
                                  final day =
                                      '${daily[i]['day']}'.split('T').first;
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      day.length >= 10
                                          ? '${day.substring(8, 10)}/${day.substring(5, 7)}'
                                          : day,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          lineBarsData: <LineChartBarData>[
                            LineChartBarData(
                              spots: spots,
                              isCurved: true,
                              preventCurveOverShooting: true,
                              color: AppColors.primary,
                              barWidth: 3,
                              dotData: FlDotData(
                                show: true,
                                getDotPainter: (_, _, _, _) =>
                                    FlDotCirclePainter(
                                  radius: 3.8,
                                  color: AppColors.surface,
                                  strokeWidth: 2.5,
                                  strokeColor: AppColors.primary,
                                ),
                              ),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: <Color>[
                                    AppColors.primary.withValues(alpha: 0.22),
                                    AppColors.primary.withValues(alpha: 0.02),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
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
      ),
    );
  }

  Widget _topItemsCard(List<dynamic> items, {required bool compact}) {
    final maxQty = items.isEmpty
        ? 1.0
        : items
            .map((e) => double.tryParse('${e['qty'] ?? 0}') ?? 0)
            .fold<double>(1, (a, b) => a > b ? a : b);

    Widget buildItemRow(int i) {
      final item = items[i];
      final qtyNum = double.tryParse('${item['qty'] ?? 0}') ?? 0;
      final qtyLabel = qtyNum.truncateToDouble() == qtyNum
          ? qtyNum.toStringAsFixed(0)
          : qtyNum.toStringAsFixed(1);
      final ratio = (qtyNum / maxQty).clamp(0.08, 1.0);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 14,
                backgroundColor:
                    i == 0 ? AppColors.accentGold : AppColors.primarySoft,
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    color: i == 0 ? Colors.white : AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  td(item['name']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle.copyWith(fontSize: 13.5),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppStatusChip.count(
                tr('$qtyLabel×', '$qtyLabel sold', '$qtyLabel phần'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 2),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: AppColors.surfaceAlt,
              color: i == 0
                  ? AppColors.primary
                  : AppColors.primary.withValues(alpha: 0.65),
            ),
          ),
        ],
      );
    }

    final header = _sectionHeader(
      icon: Icons.local_fire_department_rounded,
      iconColor: AppColors.warning,
      iconBg: AppColors.warningBg,
      title: tr('Beliebteste Gerichte', 'Top Selling Dishes', 'Top món bán chạy'),
      subtitle: tr(
        'Rangliste nach verkauften Portionen',
        'Ranked by quantity sold',
        'Xếp hạng theo số lượng phần đã bán',
      ),
    );

    if (compact) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              header,
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty)
                const AppEmptyState(
                  icon: Icons.restaurant_menu_rounded,
                  title: 'Chưa có dữ liệu món bán chạy',
                  subtitle: 'Món bán chạy sẽ hiển thị khi có đơn hoàn tất.',
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm + 2),
                  itemBuilder: (_, i) => buildItemRow(i),
                ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 372,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg - 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              header,
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty)
                const Expanded(
                  child: AppEmptyState(
                    icon: Icons.restaurant_menu_rounded,
                    title: 'Chưa có dữ liệu món bán chạy',
                    subtitle: 'Món bán chạy sẽ hiển thị khi có đơn hoàn tất.',
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm + 2),
                    itemBuilder: (_, i) => buildItemRow(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _recentActivityCard(
    List<Map<String, dynamic>> orders,
    Map<int, String> tableNames, {
    required bool compact,
  }) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg - 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _sectionHeader(
              icon: Icons.history_rounded,
              iconColor: AppColors.info,
              iconBg: AppColors.infoBg,
              title: tr('Letzte Aktivitäten', 'Recent Activity', 'Hoạt động gần đây'),
              subtitle: tr(
                'Neueste Bestellungen im gewählten Zeitraum',
                'Latest orders in selected period',
                'Các đơn hàng phát sinh mới nhất trong khoảng đã chọn',
              ),
              trailing: AppStatusChip.count(
                tr('${orders.length} Bons', '${orders.length} orders', '${orders.length} đơn'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (orders.isEmpty)
              const AppEmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'Chưa có hoạt động gần đây',
                subtitle: 'Không có đơn hàng nào trong khoảng thời gian này.',
              )
            else
              Column(
                children: <Widget>[
                  for (var i = 0; i < orders.length; i++) ...<Widget>[
                    if (i > 0) const Divider(height: 1),
                    _recentOrderRow(orders[i], tableNames),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _recentOrderRow(
    Map<String, dynamic> order,
    Map<int, String> tableNames,
  ) {
    final code = '${order['order_code'] ?? '#${order['id'] ?? ''}'}'.trim();
    final tableId = int.tryParse('${order['table_id'] ?? ''}');
    final tableLabel = tableId == null
        ? 'Mang về'
        : (tableNames[tableId] ?? 'Bàn #$tableId');
    final created = _formatShortDateTime('${order['created_at'] ?? ''}');
    final statusStyle = AppColors.orderStatusStyle('${order['status'] ?? ''}');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: statusStyle.background,
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(
              Icons.receipt_outlined,
              size: 19,
              color: statusStyle.color,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        code,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatMoney(order['total']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 14,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    AppStatusChip.fromStatus(statusStyle, showDot: true),
                    Text(
                      '$tableLabel · $created',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dailyBreakdownCard(List<dynamic> daily, {bool compact = false}) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg - 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _sectionHeader(
              icon: Icons.calendar_today_rounded,
              iconColor: AppColors.success,
              iconBg: AppColors.successBg,
              title: tr('Tagesumsatz im Detail', 'Daily Revenue Breakdown', 'Chi tiết doanh thu theo ngày'),
              subtitle: tr(
                'Tägliche Zusammenfassung bezahlter Rechnungen (€)',
                'Daily summary of completed orders (€)',
                'Tổng hợp doanh thu các đơn hoàn tất từng ngày',
              ),
              trailing: AppStatusChip.count(
                tr('${daily.length} Tage', '${daily.length} days', '${daily.length} ngày'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (daily.isEmpty)
              const AppEmptyState(
                icon: Icons.event_busy_rounded,
                title: 'Chưa có phát sinh doanh thu',
                subtitle:
                    'Không có hóa đơn hoàn tất trong khoảng thời gian đã chọn.',
              )
            else if (compact)
              Column(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: const Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Ngày ghi nhận',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Flexible(
                          child: Text(
                            'Doanh thu',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var i = 0; i < daily.length; i++) ...<Widget>[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md - 4,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              _formatDayVi('${daily[i]['day'] ?? ''}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              formatMoney(daily[i]['revenue']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: AppTextStyles.cardTitle.copyWith(
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const <DataColumn>[
                      DataColumn(label: Text('Ngày ghi nhận')),
                      DataColumn(label: Text('Doanh thu hoàn tất')),
                    ],
                    rows: <DataRow>[
                      for (final row in daily)
                        DataRow(
                          cells: <DataCell>[
                            DataCell(
                              Text(
                                _formatDayVi('${row['day'] ?? ''}'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                formatMoney(row['revenue']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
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
  }

  Widget _sectionHeader({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, color: iconColor, size: 19),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sectionTitle.copyWith(fontSize: 15.5),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ],
    );
  }
}
