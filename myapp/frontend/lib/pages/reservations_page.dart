import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/design_tokens.dart';
import '../core/format.dart';
import '../core/realtime_sync.dart';

class ReservationsPage extends StatefulWidget {
  const ReservationsPage({super.key});

  @override
  State<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends State<ReservationsPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  StreamSubscription<Map<String, dynamic>>? _wsSub;

  List<Map<String, dynamic>> _reservations = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _tables = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _areas = const <Map<String, dynamic>>[];
  Map<String, dynamic> _summary = const <String, dynamic>{};

  String _statusFilter = 'ALL';
  String _dateFilter = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
    _wsSub = RealtimeSync.instance.listen((event) {
      final type = '${event['type'] ?? ''}';
      if (type == 'NEW_RESERVATION' ||
          type == 'RESERVATION_UPDATED' ||
          type == 'NEW_ORDER' ||
          type == 'ORDER_PAID') {
        _loadData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final qp = <String, String>{};
      if (_statusFilter != 'ALL') qp['status'] = _statusFilter;
      if (_dateFilter.isNotEmpty) qp['date'] = _dateFilter;
      if (_searchCtrl.text.trim().isNotEmpty) qp['q'] = _searchCtrl.text.trim();

      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        Api.get('/reservations', queryParameters: qp),
        Api.get('/tables'),
        Api.get('/areas'),
      ]);

      if (!mounted) return;
      final resMap = results[0] is Map
          ? Map<String, dynamic>.from(results[0] as Map)
          : <String, dynamic>{};
      final rawList = (resMap['reservations'] as List?) ?? const <dynamic>[];
      final rawTables = (results[1] as List?) ?? const <dynamic>[];
      final rawAreas = (results[2] as List?) ?? const <dynamic>[];

      setState(() {
        _reservations = rawList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _summary = resMap['summary'] is Map
            ? Map<String, dynamic>.from(resMap['summary'] as Map)
            : <String, dynamic>{};
        _tables = rawTables
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _areas = rawAreas
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _loading = false;
        });
      }
    }
  }

  StatusStyle _statusStyle(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return const StatusStyle(
          color: AppColors.warning,
          background: AppColors.warningBg,
          label: 'Chờ xác nhận',
        );
      case 'CONFIRMED':
        return const StatusStyle(
          color: AppColors.info,
          background: AppColors.infoBg,
          label: 'Đã giữ bàn',
        );
      case 'SEATED':
        return const StatusStyle(
          color: AppColors.success,
          background: AppColors.successBg,
          label: 'Đang ngồi (POS)',
        );
      case 'COMPLETED':
        return const StatusStyle(
          color: AppColors.primaryDark,
          background: AppColors.primarySoft,
          label: 'Hoàn tất',
        );
      case 'CANCELLED':
        return const StatusStyle(
          color: AppColors.danger,
          background: AppColors.dangerBg,
          label: 'Đã hủy',
        );
      default:
        return StatusStyle(
          color: AppColors.textMuted,
          background: AppColors.surfaceAlt,
          label: status,
        );
    }
  }

  Future<void> _showAssignAndConfirmDialog(Map<String, dynamic> res) async {
    int? selectedTableId = int.tryParse('${res['table_id'] ?? ''}');
    final noteCtrl = TextEditingController(text: '${res['admin_note'] ?? ''}');
    final partySize = int.tryParse('${res['party_size'] ?? 2}') ?? 2;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Duyệt & Xếp bàn • ${res['reservation_code']}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Khách: ${res['guest_name']} (${res['guest_phone']}) • $partySize khách\nNgày giờ: ${res['reservation_time']} • ${res['reservation_date']}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int?>(
                  initialValue: _tables.any(
                    (t) => int.tryParse('${t['table_id']}') == selectedTableId,
                  )
                      ? selectedTableId
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Chọn bàn phục vụ',
                    border: OutlineInputBorder(),
                  ),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('-- Chưa gán bàn cụ thể --'),
                    ),
                    ..._tables.map((t) {
                      final tid = int.tryParse('${t['table_id'] ?? t['id']}') ?? 0;
                      final cap = t['capacity'] ?? 4;
                      final st = '${t['status'] ?? 'AVAILABLE'}';
                      return DropdownMenuItem<int?>(
                        value: tid,
                        child: Text(
                          '${t['table_name']} ($cap ghế • $st)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }),
                  ],
                  onChanged: (v) => setModalState(() => selectedTableId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú Lễ tân / Bếp',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Đóng'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xác nhận giữ bàn'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await Api.put('/reservations/${res['reservation_id']}', <String, dynamic>{
        'status': 'CONFIRMED',
        'table_id': selectedTableId,
        'admin_note': noteCtrl.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã xác nhận lịch đặt ${res['reservation_code']} (đồng bộ sang Website khách)',
          ),
        ),
      );
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _seatGuestToPos(Map<String, dynamic> res) async {
    int? tableId = int.tryParse('${res['table_id'] ?? ''}');
    if (tableId == null || tableId <= 0) {
      final avail = _tables
          .where((t) => '${t['status']}' != 'OCCUPIED' && '${t['status']}' != 'DISABLED')
          .toList();
      if (avail.isNotEmpty) {
        tableId = int.tryParse('${avail.first['table_id'] ?? avail.first['id']}');
      }
      final picked = await showDialog<int?>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) => AlertDialog(
            title: Text('Chọn bàn mở POS • ${res['guest_name']}'),
            content: DropdownButtonFormField<int?>(
              initialValue: tableId,
              decoration: const InputDecoration(
                labelText: 'Bàn trống / Bàn đã đặt',
                border: OutlineInputBorder(),
              ),
              items: avail.map((t) {
                final tid = int.tryParse('${t['table_id'] ?? t['id']}') ?? 0;
                return DropdownMenuItem<int?>(
                  value: tid,
                  child: Text('${t['table_name']} (${t['capacity']} ghế)'),
                );
              }).toList(),
              onChanged: (v) => setModalState(() => tableId = v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, tableId),
                child: const Text('Nhận khách & Mở POS'),
              ),
            ],
          ),
        ),
      );
      if (picked == null) return;
      tableId = picked;
    }

    try {
      final resp = await Api.post(
        '/reservations/${res['reservation_id']}/seat',
        <String, dynamic>{'table_id': tableId},
      );
      if (!mounted) return;
      final orderCode = resp is Map ? '${resp['order_code'] ?? ''}' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã chuyển khách vào bàn & tạo đơn POS $orderCode thành công!',
          ),
          action: SnackBarAction(
            label: 'Mở POS',
            onPressed: () => context.go('/layout'),
          ),
        ),
      );
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _updateStatus(int resId, String status) async {
    try {
      await Api.put('/reservations/$resId', <String, dynamic>{'status': status});
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _showCreateDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final todayIso = DateTime.now().toIso8601String().substring(0, 10);
    final dateCtrl = TextEditingController(text: todayIso);
    final timeCtrl = TextEditingController(text: '19:00');
    int partySize = 2;
    int? areaId = _areas.isNotEmpty
        ? int.tryParse('${_areas.first['area_id'] ?? _areas.first['id']}')
        : null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Tạo lịch đặt bàn qua Hotline / Trực tiếp'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên khách hàng *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dateCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Ngày (YYYY-MM-DD)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: timeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Giờ (HH:MM)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: partySize,
                    decoration: const InputDecoration(
                      labelText: 'Số lượng khách',
                      border: OutlineInputBorder(),
                    ),
                    items: const [2, 4, 6, 8, 10, 12]
                        .map(
                          (n) => DropdownMenuItem<int>(
                            value: n,
                            child: Text('$n khách'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModalState(() => partySize = v ?? 2),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Yêu cầu đặc biệt',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu lịch đặt'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    try {
      await Api.post('/reservations', <String, dynamic>{
        'guest_name': nameCtrl.text.trim(),
        'guest_phone': phoneCtrl.text.trim(),
        'reservation_date': dateCtrl.text.trim(),
        'reservation_time': timeCtrl.text.trim(),
        'party_size': partySize,
        'area_id': areaId,
        'special_requests': noteCtrl.text.trim(),
        'status': 'CONFIRMED',
      });
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  Widget _kpiChip(String label, Object? value, Color color, Color bg) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 36,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${value ?? 0}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: color,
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

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);

    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quản lý Đặt bàn & Đón khách',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Đồng bộ thời gian thực từ Customer Website sang Lễ tân & Quầy POS',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Tải lại',
                    onPressed: () => _loadData(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: _showCreateDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Đặt bàn mới'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Summary Strip
          if (!isMobile)
            Row(
              children: [
                _kpiChip(
                  'Chờ xác nhận',
                  _summary['pending'],
                  AppColors.warning,
                  AppColors.warningBg,
                ),
                const SizedBox(width: 12),
                _kpiChip(
                  'Đã giữ bàn',
                  _summary['confirmed'],
                  AppColors.info,
                  AppColors.infoBg,
                ),
                const SizedBox(width: 12),
                _kpiChip(
                  'Đang ngồi POS',
                  _summary['seated'],
                  AppColors.success,
                  AppColors.successBg,
                ),
                const SizedBox(width: 12),
                _kpiChip(
                  'Lịch hôm nay',
                  _summary['today_active'],
                  AppColors.primary,
                  AppColors.primarySoft,
                ),
              ],
            ),
          const SizedBox(height: 14),

          // Filter Bar
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isMobile ? double.infinity : 290,
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _loadData(),
                  decoration: InputDecoration(
                    hintText: 'Tìm mã RSV, tên khách, SĐT...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 19),
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              for (final st in const <List<String>>[
                ['ALL', 'Tất cả'],
                ['PENDING', 'Chờ duyệt'],
                ['CONFIRMED', 'Đã giữ bàn'],
                ['SEATED', 'Đang ngồi'],
                ['COMPLETED', 'Hoàn tất'],
                ['CANCELLED', 'Đã hủy'],
              ])
                ChoiceChip(
                  label: Text(st[1]),
                  selected: _statusFilter == st[0],
                  onSelected: (_) {
                    setState(() => _statusFilter = st[0]);
                    _loadData();
                  },
                ),
              FilterChip(
                label: Text(_dateFilter.isEmpty ? 'Mọi ngày' : 'Hôm nay ($_dateFilter)'),
                selected: _dateFilter.isNotEmpty,
                onSelected: (v) {
                  setState(() {
                    _dateFilter = v
                        ? DateTime.now().toIso8601String().substring(0, 10)
                        : '';
                  });
                  _loadData();
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // List Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text('Lỗi: $_error'))
                    : _reservations.isEmpty
                        ? const Center(
                            child: Text(
                              'Chưa có lịch đặt bàn nào khớp với bộ lọc hiện tại.',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _reservations.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final r = _reservations[index];
                              final status = '${r['status'] ?? 'PENDING'}'.toUpperCase();
                              final style = _statusStyle(status);
                              final items = (r['items'] as List?) ?? const <dynamic>[];
                              final resId = int.tryParse('${r['reservation_id'] ?? r['id']}') ?? 0;

                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${r['reservation_code']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 15.5,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: style.background,
                                                borderRadius: BorderRadius.circular(99),
                                              ),
                                              child: Text(
                                                style.label,
                                                style: TextStyle(
                                                  color: style.color,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          '📅 ${r['reservation_date']}  •  🕒 ${r['reservation_time']}  •  👥 ${r['party_size']} khách',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Khách: ${r['guest_name']}  |  SĐT: ${r['guest_phone']}'
                                      '${'${r['area_name'] ?? ''}'.isNotEmpty ? '  |  Khu vực: ${r['area_name']}' : ''}'
                                      '${'${r['table_name'] ?? ''}'.isNotEmpty ? '  |  Bàn: ${r['table_name']}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    if ('${r['occasion'] ?? ''}'.isNotEmpty ||
                                        '${r['special_requests'] ?? ''}'.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          [
                                            if ('${r['occasion'] ?? ''}'.isNotEmpty)
                                              'Dịp: ${r['occasion']}',
                                            if ('${r['dietary_notes'] ?? ''}'.isNotEmpty)
                                              'Lưu ý: ${r['dietary_notes']}',
                                            if ('${r['special_requests'] ?? ''}'.isNotEmpty)
                                              'Yêu cầu: ${r['special_requests']}',
                                          ].join(' • '),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.accentGold,
                                          ),
                                        ),
                                      ),
                                    if (items.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Món đặt trước (${items.length}): ' +
                                                items.map((it) {
                                                  final m = it as Map;
                                                  return '${m['product_name']} x${m['quantity']} (${formatMoney(m['unit_price'])})';
                                                }).join(', '),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        if (status == 'PENDING' || status == 'CONFIRMED')
                                          OutlinedButton.icon(
                                            onPressed: () =>
                                                _showAssignAndConfirmDialog(r),
                                            icon: const Icon(
                                              Icons.event_available_rounded,
                                              size: 17,
                                            ),
                                            label: Text(
                                              status == 'PENDING'
                                                  ? 'Duyệt & Xếp bàn'
                                                  : 'Đổi bàn xếp',
                                            ),
                                          ),
                                        if (status == 'PENDING' || status == 'CONFIRMED')
                                          FilledButton.icon(
                                            onPressed: () => _seatGuestToPos(r),
                                            icon: const Icon(
                                              Icons.point_of_sale_rounded,
                                              size: 17,
                                            ),
                                            label: const Text('Nhận khách → Mở POS'),
                                          ),
                                        if (status == 'SEATED') ...[
                                          FilledButton.tonalIcon(
                                            onPressed: () => context.go('/layout'),
                                            icon: const Icon(
                                              Icons.receipt_long_rounded,
                                              size: 17,
                                            ),
                                            label: Text(
                                              'Mở đơn POS ${r['seated_order_code'] ?? ''}',
                                            ),
                                          ),
                                          OutlinedButton(
                                            onPressed: () =>
                                                _updateStatus(resId, 'COMPLETED'),
                                            child: const Text('Đánh dấu Hoàn tất'),
                                          ),
                                        ],
                                        if (status == 'PENDING' || status == 'CONFIRMED')
                                          TextButton(
                                            style: TextButton.styleFrom(
                                              foregroundColor: AppColors.danger,
                                            ),
                                            onPressed: () =>
                                                _updateStatus(resId, 'CANCELLED'),
                                            child: const Text('Hủy lịch'),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
