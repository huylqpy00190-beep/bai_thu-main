import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/design_tokens.dart';
import '../core/format.dart';
import '../core/realtime_sync.dart';
import '../widgets/common/app_filter_picker.dart';

class ReservationsPage extends StatefulWidget {
  const ReservationsPage({super.key});

  @override
  State<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends State<ReservationsPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  Timer? _searchDebounce;

  List<Map<String, dynamic>> _reservations = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _tables = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _areas = const <Map<String, dynamic>>[];
  Map<String, dynamic> _summary = const <String, dynamic>{};

  String _statusFilter = 'ALL';
  int? _areaFilterId;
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
          type == 'POS_ORDER' ||
          type == 'ORDER_PAID' ||
          type == 'REFRESH' ||
          type == 'DATA_CHANGED') {
        _loadData(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _wsSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      if (mounted) _loadData();
    });
  }

  int _areaIdOf(Map<String, dynamic> a) =>
      int.tryParse('${a['area_id'] ?? a['id'] ?? 0}') ?? 0;

  int _tableIdOf(Map<String, dynamic> t) =>
      int.tryParse('${t['table_id'] ?? t['id'] ?? 0}') ?? 0;

  int? _tableAreaIdOf(Map<String, dynamic> t) {
    final v = int.tryParse('${t['area_id'] ?? ''}');
    return (v != null && v > 0) ? v : null;
  }

  String _areaNameById(int? areaId) {
    if (areaId == null || areaId <= 0) return '';
    for (final a in _areas) {
      if (_areaIdOf(a) == areaId) return '${a['area_name'] ?? ''}';
    }
    return '';
  }

  String _tableStatusLabel(String rawStatus) {
    switch (rawStatus.trim().toUpperCase()) {
      case 'AVAILABLE':
        return tr('Frei', 'Available', 'Bàn trống');
      case 'RESERVED':
        return tr('Reserviert', 'Reserved', 'Đã giữ bàn');
      case 'OCCUPIED':
        return tr('Besetzt', 'Occupied', 'Đang có khách');
      case 'DISABLED':
        return tr('Pausiert', 'Disabled', 'Tạm ngưng');
      default:
        return rawStatus;
    }
  }

  List<Map<String, dynamic>> _tablesForArea(
    int? areaId, {
    bool excludeOccupied = false,
  }) {
    return _tables.where((t) {
      final st = '${t['status'] ?? 'AVAILABLE'}'.toUpperCase();
      if (st == 'DISABLED') return false;
      if (excludeOccupied && st == 'OCCUPIED') return false;
      if (areaId != null && areaId > 0 && _tableAreaIdOf(t) != areaId) {
        return false;
      }
      return true;
    }).toList();
  }

  int? _pickBestTableForArea({
    required int? areaId,
    required int partySize,
    bool excludeOccupied = false,
  }) {
    final pool = _tablesForArea(areaId, excludeOccupied: excludeOccupied);
    if (pool.isEmpty) return null;

    final availFit = pool.where((t) {
      final st = '${t['status'] ?? 'AVAILABLE'}'.toUpperCase();
      final cap = int.tryParse('${t['capacity'] ?? 4}') ?? 4;
      return st == 'AVAILABLE' && cap >= partySize;
    }).toList()
      ..sort(
        (a, b) => (int.tryParse('${a['capacity'] ?? 4}') ?? 4)
            .compareTo(int.tryParse('${b['capacity'] ?? 4}') ?? 4),
      );
    if (availFit.isNotEmpty) return _tableIdOf(availFit.first);

    final anyAvail = pool
        .where((t) => '${t['status'] ?? 'AVAILABLE'}'.toUpperCase() == 'AVAILABLE')
        .toList();
    if (anyAvail.isNotEmpty) return _tableIdOf(anyAvail.first);

    final nonOccupied = pool
        .where((t) => '${t['status'] ?? ''}'.toUpperCase() != 'OCCUPIED')
        .toList();
    if (nonOccupied.isNotEmpty) return _tableIdOf(nonOccupied.first);

    return excludeOccupied ? null : _tableIdOf(pool.first);
  }

  String _posUrlFor({int? areaId, int? tableId}) {
    final qp = <String>[];
    if (areaId != null && areaId > 0) qp.add('area_id=$areaId');
    if (tableId != null && tableId > 0) qp.add('table_id=$tableId');
    return qp.isEmpty ? '/layout' : '/layout?${qp.join('&')}';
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
      if (_areaFilterId != null && _areaFilterId! > 0) {
        qp['area_id'] = '$_areaFilterId';
      }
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
        return StatusStyle(
          color: AppColors.warning,
          background: AppColors.warningBg,
          label: tr('Ausstehend', 'Pending', 'Chờ xác nhận'),
        );
      case 'CONFIRMED':
        return StatusStyle(
          color: AppColors.info,
          background: AppColors.infoBg,
          label: tr('Reserviert', 'Reserved', 'Đã giữ bàn'),
        );
      case 'SEATED':
        return StatusStyle(
          color: AppColors.success,
          background: AppColors.successBg,
          label: tr('Am Tisch (POS)', 'Seated (POS)', 'Đang ngồi (POS)'),
        );
      case 'COMPLETED':
        return StatusStyle(
          color: AppColors.primaryDark,
          background: AppColors.primarySoft,
          label: tr('Abgeschlossen', 'Completed', 'Hoàn tất'),
        );
      case 'CANCELLED':
        return StatusStyle(
          color: AppColors.danger,
          background: AppColors.dangerBg,
          label: tr('Storniert', 'Cancelled', 'Đã hủy'),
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
    final isMobile = AppBreakpoints.isMobile(context);
    final partySize = int.tryParse('${res['party_size'] ?? 2}') ?? 2;
    final noteCtrl = TextEditingController(text: '${res['admin_note'] ?? ''}');

    final int? requestedAreaId = int.tryParse('${res['area_id'] ?? ''}');
    final String requestedAreaName = '${res['area_name'] ?? ''}'.trim().isNotEmpty
        ? '${res['area_name']}'.trim()
        : _areaNameById(requestedAreaId);

    int? selectedTableId = int.tryParse('${res['table_id'] ?? ''}');
    if (selectedTableId != null && selectedTableId <= 0) {
      selectedTableId = null;
    }

    int? selectedAreaId = (requestedAreaId != null &&
            requestedAreaId > 0 &&
            _areas.any((a) => _areaIdOf(a) == requestedAreaId))
        ? requestedAreaId
        : null;

    if (selectedAreaId == null && selectedTableId != null) {
      for (final t in _tables) {
        if (_tableIdOf(t) == selectedTableId) {
          final ta = _tableAreaIdOf(t);
          if (ta != null && _areas.any((a) => _areaIdOf(a) == ta)) {
            selectedAreaId = ta;
          }
          break;
        }
      }
    }

    final initialPool = _tablesForArea(selectedAreaId);
    if (selectedTableId == null ||
        !initialPool.any((t) => _tableIdOf(t) == selectedTableId)) {
      selectedTableId = _pickBestTableForArea(
        areaId: selectedAreaId,
        partySize: partySize,
      );
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final visibleTables = _tablesForArea(selectedAreaId);
          final validTableId = visibleTables.any(
            (t) => _tableIdOf(t) == selectedTableId,
          )
              ? selectedTableId
              : null;

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(
              horizontal: isMobile ? 14 : 28,
              vertical: 16,
            ),
            title: Text(
              tr(
                'Bestätigen & Tisch • ${res['reservation_code']}',
                'Confirm & Assign • ${res['reservation_code']}',
                'Duyệt & Xếp bàn • ${res['reservation_code']}',
              ),
              style: TextStyle(
                fontSize: isMobile ? 17 : 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        'Gast: ${res['guest_name']} (${res['guest_phone']}) • $partySize Gäste\nTermin: ${res['reservation_time']} • ${res['reservation_date']}',
                        'Guest: ${res['guest_name']} (${res['guest_phone']}) • $partySize guests\nTime: ${res['reservation_time']} • ${res['reservation_date']}',
                        'Khách: ${res['guest_name']} (${res['guest_phone']}) • $partySize khách\nNgày giờ: ${res['reservation_time']} • ${res['reservation_date']}',
                      ),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    if (requestedAreaName.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.place_rounded,
                              size: 16,
                              color: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                tr(
                                  'Vom Gast gewählt: ${td(requestedAreaName)}',
                                  'Guest selected: ${td(requestedAreaName)}',
                                  'Khách đã chọn khu vực: $requestedAreaName',
                                ),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int?>(
                      key: ValueKey<String>('confirm_area_$selectedAreaId'),
                      isExpanded: true,
                      initialValue: selectedAreaId,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Servicebereich wählen',
                          'Select Dining Area',
                          'Chọn khu vực phục vụ',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            tr('Alle Bereiche', 'All Areas', 'Tất cả khu vực'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ..._areas.map((a) {
                          final aid = _areaIdOf(a);
                          final freeCount = _tablesForArea(
                            aid,
                            excludeOccupied: true,
                          ).length;
                          return DropdownMenuItem<int?>(
                            value: aid,
                            child: Text(
                              tr(
                                '${td(a['area_name'])} ($freeCount frei)',
                                '${td(a['area_name'])} ($freeCount free)',
                                '${a['area_name']} ($freeCount bàn trống)',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (nextArea) {
                        setModalState(() {
                          selectedAreaId = nextArea;
                          final nextPool = _tablesForArea(nextArea);
                          if (selectedTableId == null ||
                              !nextPool.any(
                                (t) => _tableIdOf(t) == selectedTableId,
                              )) {
                            selectedTableId = _pickBestTableForArea(
                              areaId: nextArea,
                              partySize: partySize,
                            );
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      key: ValueKey<String>(
                        'confirm_table_${selectedAreaId}_$validTableId',
                      ),
                      isExpanded: true,
                      initialValue: validTableId,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Tisch zuweisen',
                          'Select Table',
                          'Chọn bàn phục vụ',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            tr(
                              '-- Noch keinen Tisch zuweisen --',
                              '-- No specific table yet --',
                              '-- Chưa gán bàn cụ thể --',
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...visibleTables.map((t) {
                          final tid = _tableIdOf(t);
                          final cap = t['capacity'] ?? 4;
                          final stLabel = _tableStatusLabel(
                            '${t['status'] ?? 'AVAILABLE'}',
                          );
                          final areaSuffix = selectedAreaId == null
                              ? ' • ${td(_areaNameById(_tableAreaIdOf(t)))}'
                              : '';
                          return DropdownMenuItem<int?>(
                            value: tid,
                            child: Text(
                              tr(
                                '${td(t['table_name'])} ($cap Plätze • $stLabel$areaSuffix)',
                                '${td(t['table_name'])} ($cap seats • $stLabel$areaSuffix)',
                                '${t['table_name']} ($cap ghế • $stLabel$areaSuffix)',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (nextTable) {
                        setModalState(() {
                          selectedTableId = nextTable;
                          if (nextTable != null && selectedAreaId == null) {
                            for (final t in _tables) {
                              if (_tableIdOf(t) == nextTable) {
                                final ta = _tableAreaIdOf(t);
                                if (ta != null &&
                                    _areas.any((a) => _areaIdOf(a) == ta)) {
                                  selectedAreaId = ta;
                                }
                                break;
                              }
                            }
                          }
                        });
                      },
                    ),
                    if (selectedAreaId != null && visibleTables.isEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        tr(
                          'In diesem Bereich sind noch keine Tische angelegt.',
                          'No tables available in this area yet.',
                          'Khu vực này hiện chưa có bàn nào. Bạn có thể giữ khu vực này hoặc chọn sang khu vực khác.',
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Notiz für Empfang / Küche',
                          'Host / Kitchen Note',
                          'Ghi chú Lễ tân / Bếp',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(td('Đóng')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  tr('Tisch bestätigen', 'Confirm Table', 'Xác nhận giữ bàn'),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      int? effectiveAreaId = selectedAreaId;
      if (selectedTableId != null) {
        for (final t in _tables) {
          if (_tableIdOf(t) == selectedTableId) {
            effectiveAreaId = _tableAreaIdOf(t) ?? effectiveAreaId;
            break;
          }
        }
      }
      await Api.put('/reservations/${res['reservation_id']}', <String, dynamic>{
        'status': 'CONFIRMED',
        'area_id': effectiveAreaId,
        'table_id': selectedTableId,
        'admin_note': noteCtrl.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text(
              tr(
                'Reservierung ${res['reservation_code']} bestätigt.',
                'Reservation ${res['reservation_code']} confirmed.',
                'Đã xác nhận lịch đặt ${res['reservation_code']} (đồng bộ sang Website khách)',
              ),
            ),
          ),
        );
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Text('${tr('Fehler', 'Error', 'Lỗi')}: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
    }
  }

  Future<void> _seatGuestToPos(Map<String, dynamic> res) async {
    final isMobile = AppBreakpoints.isMobile(context);
    final partySize = int.tryParse('${res['party_size'] ?? 2}') ?? 2;
    final int? requestedAreaId = int.tryParse('${res['area_id'] ?? ''}');
    final String requestedAreaName = '${res['area_name'] ?? ''}'.trim().isNotEmpty
        ? '${res['area_name']}'.trim()
        : _areaNameById(requestedAreaId);

    int? selectedAreaId = (requestedAreaId != null &&
            requestedAreaId > 0 &&
            _areas.any((a) => _areaIdOf(a) == requestedAreaId))
        ? requestedAreaId
        : null;
    int? tableId = int.tryParse('${res['table_id'] ?? ''}');

    if (tableId == null || tableId <= 0) {
      tableId = _pickBestTableForArea(
        areaId: selectedAreaId,
        partySize: partySize,
        excludeOccupied: true,
      );

      final picked = await showDialog<int?>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) {
            final availInArea = _tablesForArea(
              selectedAreaId,
              excludeOccupied: true,
            );
            final validTableId = availInArea.any((t) => _tableIdOf(t) == tableId)
                ? tableId
                : (availInArea.isNotEmpty
                    ? _tableIdOf(availInArea.first)
                    : null);
            tableId = validTableId;

            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(
                horizontal: isMobile ? 14 : 28,
                vertical: 16,
              ),
              title: Text(
                tr(
                  'Tisch für POS wählen • ${res['guest_name']}',
                  'Select POS Table • ${res['guest_name']}',
                  'Chọn bàn mở POS • ${res['guest_name']}',
                ),
                style: TextStyle(
                  fontSize: isMobile ? 17 : 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (requestedAreaName.isNotEmpty) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            tr(
                              'Vom Gast gewählt: ${td(requestedAreaName)}',
                              'Guest selected: ${td(requestedAreaName)}',
                              'Khách đã chọn khu vực: $requestedAreaName',
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      DropdownButtonFormField<int?>(
                        key: ValueKey<String>('seat_area_$selectedAreaId'),
                        isExpanded: true,
                        initialValue: selectedAreaId,
                        decoration: InputDecoration(
                          labelText: tr(
                            'Servicebereich wählen',
                            'Select Dining Area',
                            'Chọn khu vực phục vụ',
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        items: <DropdownMenuItem<int?>>[
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(
                              tr('Alle Bereiche', 'All Areas', 'Tất cả khu vực'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ..._areas.map((a) {
                            final aid = _areaIdOf(a);
                            final freeCount = _tablesForArea(
                              aid,
                              excludeOccupied: true,
                            ).length;
                            return DropdownMenuItem<int?>(
                              value: aid,
                              child: Text(
                                tr(
                                  '${td(a['area_name'])} ($freeCount verfügbar)',
                                  '${td(a['area_name'])} ($freeCount ready)',
                                  '${a['area_name']} ($freeCount bàn sẵn sàng)',
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }),
                        ],
                        onChanged: (nextArea) {
                          setModalState(() {
                            selectedAreaId = nextArea;
                            tableId = _pickBestTableForArea(
                              areaId: nextArea,
                              partySize: partySize,
                              excludeOccupied: true,
                            );
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        key: ValueKey<String>(
                          'seat_table_${selectedAreaId}_$validTableId',
                        ),
                        isExpanded: true,
                        initialValue: validTableId,
                        decoration: InputDecoration(
                          labelText: tr(
                            'Freier / reservierter Tisch',
                            'Available / Reserved Table',
                            'Bàn trống / Bàn đã giữ',
                          ),
                          border: const OutlineInputBorder(),
                        ),
                        items: availInArea.map((t) {
                          final tid = _tableIdOf(t);
                          final stLabel = _tableStatusLabel(
                            '${t['status'] ?? 'AVAILABLE'}',
                          );
                          final areaSuffix = selectedAreaId == null
                              ? ' • ${td(_areaNameById(_tableAreaIdOf(t)))}'
                              : '';
                          return DropdownMenuItem<int?>(
                            value: tid,
                            child: Text(
                              tr(
                                '${td(t['table_name'])} (${t['capacity']} Plätze • $stLabel$areaSuffix)',
                                '${td(t['table_name'])} (${t['capacity']} seats • $stLabel$areaSuffix)',
                                '${t['table_name']} (${t['capacity']} ghế • $stLabel$areaSuffix)',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => setModalState(() => tableId = v),
                      ),
                      if (availInArea.isEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          tr(
                            'In diesem Bereich ist kein Tisch frei. Bitte anderen Bereich wählen.',
                            'No free tables in this area. Please select another area above.',
                            'Khu vực này hiện không còn bàn trống. Vui lòng chọn khu vực khác ở ô phía trên.',
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(td('Hủy')),
                ),
                FilledButton(
                  onPressed: validTableId == null
                      ? null
                      : () => Navigator.pop(ctx, validTableId),
                  child: Text(
                    tr(
                      'Empfangen & POS öffnen',
                      'Seat & Open POS',
                      'Nhận khách & Mở POS',
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
      if (picked == null) return;
      tableId = picked;
    }

    int? posAreaId = selectedAreaId;
    for (final t in _tables) {
      if (_tableIdOf(t) == tableId) {
        posAreaId = _tableAreaIdOf(t) ?? posAreaId;
        break;
      }
    }

    try {
      final resp = await Api.post(
        '/reservations/${res['reservation_id']}/seat',
        <String, dynamic>{'table_id': tableId},
      );
      if (!mounted) return;
      final orderCode = resp is Map ? '${resp['order_code'] ?? ''}' : '';
      final messenger = ScaffoldMessenger.of(context);
      final router = GoRouter.of(context);
      final targetPosUrl = _posUrlFor(areaId: posAreaId, tableId: tableId);
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(
                      'Gast platziert & POS-Bon $orderCode erstellt!',
                      'Guest seated & POS order $orderCode created!',
                      'Đã chuyển khách vào bàn & tạo đơn POS $orderCode thành công!',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    router.go(targetPosUrl);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF6EE7B7),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    tr('POS öffnen', 'Open POS', 'Mở POS'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: td('Đóng'),
                  constraints: const BoxConstraints.tightFor(
                    width: 28,
                    height: 28,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 17,
                    color: Colors.white70,
                  ),
                  onPressed: messenger.hideCurrentSnackBar,
                ),
              ],
            ),
          ),
        );
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Text('${tr('Fehler', 'Error', 'Lỗi')}: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
    }
  }

  Future<void> _updateStatus(int resId, String status) async {
    try {
      await Api.put('/reservations/$resId', <String, dynamic>{'status': status});
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Text('${tr('Fehler', 'Error', 'Lỗi')}: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
    }
  }

  Future<void> _showCreateDialog() async {
    final isMobile = AppBreakpoints.isMobile(context);
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final todayIso = DateTime.now().toIso8601String().substring(0, 10);
    final dateCtrl = TextEditingController(text: todayIso);
    final timeCtrl = TextEditingController(text: '19:00');
    int partySize = 2;
    int? areaId = _areaFilterId ??
        (_areas.isNotEmpty ? _areaIdOf(_areas.first) : null);
    int? tableId = _pickBestTableForArea(
      areaId: areaId,
      partySize: partySize,
      excludeOccupied: true,
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final areaTables = _tablesForArea(areaId, excludeOccupied: true);
          final validTableId = areaTables.any((t) => _tableIdOf(t) == tableId)
              ? tableId
              : null;

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(
              horizontal: isMobile ? 14 : 28,
              vertical: 16,
            ),
            title: Text(
              tr(
                'Neue Reservierung (Telefon / Empfang)',
                'New Reservation (Phone / Walk-in)',
                'Tạo lịch đặt bàn qua Hotline / Trực tiếp',
              ),
              style: TextStyle(
                fontSize: isMobile ? 17 : 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Name des Gastes *',
                          'Guest Name *',
                          'Tên khách hàng *',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Telefonnummer *',
                          'Phone Number *',
                          'Số điện thoại *',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: dateCtrl,
                            decoration: InputDecoration(
                              labelText: tr(
                                'Datum (YYYY-MM-DD)',
                                'Date (YYYY-MM-DD)',
                                'Ngày (YYYY-MM-DD)',
                              ),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: timeCtrl,
                            decoration: InputDecoration(
                              labelText: tr(
                                'Uhrzeit (HH:MM)',
                                'Time (HH:MM)',
                                'Giờ (HH:MM)',
                              ),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: partySize,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Personenanzahl',
                          'Party Size',
                          'Số lượng khách',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      items: const [1, 2, 3, 4, 5, 6, 8, 10, 12]
                          .map(
                            (n) => DropdownMenuItem<int>(
                              value: n,
                              child: Text(
                                '$n ${tr('Gäste', 'guests', 'khách')}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setModalState(() {
                        partySize = v ?? 2;
                      }),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int?>(
                      key: ValueKey<String>('create_area_$areaId'),
                      isExpanded: true,
                      initialValue: areaId,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Servicebereich wählen',
                          'Select Dining Area',
                          'Chọn khu vực phục vụ',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            tr('Alle Bereiche', 'All Areas', 'Tất cả khu vực'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ..._areas.map((a) {
                          final aid = _areaIdOf(a);
                          return DropdownMenuItem<int?>(
                            value: aid,
                            child: Text(
                              td(a['area_name']),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (nextArea) => setModalState(() {
                        areaId = nextArea;
                        tableId = _pickBestTableForArea(
                          areaId: nextArea,
                          partySize: partySize,
                          excludeOccupied: true,
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int?>(
                      key: ValueKey<String>(
                        'create_table_${areaId}_$validTableId',
                      ),
                      isExpanded: true,
                      initialValue: validTableId,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Tisch vorreservieren (optional)',
                          'Pre-assign Table (optional)',
                          'Chọn bàn giữ trước (tùy chọn)',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      items: <DropdownMenuItem<int?>>[
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            tr(
                              '-- Tisch später zuweisen --',
                              '-- Assign table later --',
                              '-- Xếp bàn sau --',
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...areaTables.map((t) {
                          final tid = _tableIdOf(t);
                          final stLabel = _tableStatusLabel(
                            '${t['status'] ?? 'AVAILABLE'}',
                          );
                          return DropdownMenuItem<int?>(
                            value: tid,
                            child: Text(
                              tr(
                                '${td(t['table_name'])} (${t['capacity']} Plätze • $stLabel)',
                                '${td(t['table_name'])} (${t['capacity']} seats • $stLabel)',
                                '${t['table_name']} (${t['capacity']} ghế • $stLabel)',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (nextTable) => setModalState(() {
                        tableId = nextTable;
                      }),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteCtrl,
                      decoration: InputDecoration(
                        labelText: tr(
                          'Besondere Wünsche',
                          'Special Requests',
                          'Yêu cầu đặc biệt',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(td('Hủy')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  tr(
                    'Reservierung speichern',
                    'Save Reservation',
                    'Lưu lịch đặt',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    if (ok != true) return;
    try {
      int? effectiveAreaId = areaId;
      if (tableId != null) {
        for (final t in _tables) {
          if (_tableIdOf(t) == tableId) {
            effectiveAreaId = _tableAreaIdOf(t) ?? effectiveAreaId;
            break;
          }
        }
      }
      await Api.post('/reservations', <String, dynamic>{
        'guest_name': nameCtrl.text.trim(),
        'guest_phone': phoneCtrl.text.trim(),
        'reservation_date': dateCtrl.text.trim(),
        'reservation_time': timeCtrl.text.trim(),
        'party_size': partySize,
        'area_id': effectiveAreaId,
        'table_id': tableId,
        'special_requests': noteCtrl.text.trim(),
        'status': 'CONFIRMED',
      });
      _loadData(silent: true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Text('${tr('Fehler', 'Error', 'Lỗi')}: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
    }
  }

  Widget _desktopKpiChip(
    String label,
    Object? value,
    Color color, {
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active ? color : AppColors.border,
                width: active ? 1.8 : 1,
              ),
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
        ),
      ),
    );
  }

  Widget _mobileMiniKpiTile({
    required String label,
    required Object? value,
    required Color color,
    required Color softBg,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: active ? softBg : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? color : AppColors.border,
                width: active ? 1.6 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${value ?? 0}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.8,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? AppColors.textPrimary : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _toggleKpiStatus(String targetStatus) {
    setState(() {
      _statusFilter = _statusFilter == targetStatus ? 'ALL' : targetStatus;
    });
    _loadData();
  }

  void _toggleTodayFilter() {
    setState(() {
      _dateFilter = _dateFilter.isEmpty
          ? DateTime.now().toIso8601String().substring(0, 10)
          : '';
    });
    _loadData();
  }

  List<List<String>> _statusOptions() => <List<String>>[
        ['ALL', tr('Alle', 'All', 'Tất cả')],
        ['PENDING', tr('Offen', 'Pending', 'Chờ duyệt')],
        ['CONFIRMED', tr('Reserviert', 'Reserved', 'Đã giữ bàn')],
        ['SEATED', tr('Am Tisch', 'Seated', 'Đang ngồi')],
        ['COMPLETED', tr('Fertig', 'Completed', 'Hoàn tất')],
        ['CANCELLED', tr('Storniert', 'Cancelled', 'Đã hủy')],
      ];

  Widget _buildSearchField({required bool isMobile}) {
    final hasQuery = _searchCtrl.text.isNotEmpty;
    return TextField(
      controller: _searchCtrl,
      onChanged: _onSearchChanged,
      onSubmitted: (_) {
        _searchDebounce?.cancel();
        _loadData();
      },
      style: TextStyle(fontSize: isMobile ? 13.5 : 14),
      decoration: InputDecoration(
        hintText: tr(
          'RSV-Code, Name, Telefon...',
          'RSV code, guest, phone...',
          'Tìm mã RSV, tên khách, SĐT...',
        ),
        hintStyle: TextStyle(
          fontSize: isMobile ? 13 : 13.5,
          color: AppColors.textMuted,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: isMobile ? 18 : 19,
          color: AppColors.textMuted,
        ),
        prefixIconConstraints: BoxConstraints(
          minWidth: isMobile ? 36 : 42,
          minHeight: isMobile ? 38 : 42,
        ),
        suffixIcon: hasQuery
            ? IconButton(
                tooltip: td('Đóng'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 17),
                onPressed: () {
                  _searchCtrl.clear();
                  _searchDebounce?.cancel();
                  setState(() {});
                  _loadData();
                },
              )
            : null,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: isMobile ? 9 : 11,
        ),
        filled: true,
        fillColor: AppColors.surface,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String text,
    Color? iconColor,
    Color? bgColor,
    Color? textColor,
    bool bold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor ?? AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13.5,
            color: iconColor ?? AppColors.textSecondary,
          ),
          const SizedBox(width: 4.5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.2,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: textColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReservationCard(
    Map<String, dynamic> r, {
    required bool isMobile,
  }) {
    final status = '${r['status'] ?? 'PENDING'}'.toUpperCase();
    final style = _statusStyle(status);
    final items = (r['items'] as List?) ?? const <dynamic>[];
    final resId = int.tryParse('${r['reservation_id'] ?? r['id']}') ?? 0;
    final rAreaId = int.tryParse('${r['area_id'] ?? ''}');
    final rTableId = int.tryParse('${r['table_id'] ?? ''}');

    final rawAreaName = '${r['area_name'] ?? ''}'.trim().isNotEmpty
        ? '${r['area_name']}'.trim()
        : _areaNameById(rAreaId);
    final rawTableName = '${r['table_name'] ?? ''}'.trim();
    final guestName = '${r['guest_name'] ?? ''}'.trim();
    final guestPhone = '${r['guest_phone'] ?? ''}'.trim();

    final notesList = <String>[
      if ('${r['occasion'] ?? ''}'.trim().isNotEmpty)
        '${tr('Anlass', 'Occasion', 'Dịp')}: ${td(r['occasion'])}',
      if ('${r['dietary_notes'] ?? ''}'.trim().isNotEmpty)
        '${tr('Hinweis', 'Note', 'Lưu ý')}: ${r['dietary_notes']}',
      if ('${r['special_requests'] ?? ''}'.trim().isNotEmpty)
        '${tr('Wunsch', 'Request', 'Yêu cầu')}: ${r['special_requests']}',
    ];

    if (isMobile) {
      return Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: status == 'PENDING'
                ? AppColors.warning.withValues(alpha: 0.45)
                : AppColors.border,
          ),
          boxShadow: AppShadows.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Reservation Code + Status Pill + Party Size Pill
            Row(
              children: [
                Flexible(
                  child: Text(
                    '${r['reservation_code']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.5,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: style.background,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    style.label,
                    style: TextStyle(
                      color: style.color,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.2,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7.5,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.people_alt_outlined,
                        size: 13,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${r['party_size']} ${tr('Gäste', 'guests', 'khách')}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),

            // Row 2: Guest Name & Phone (clean 1-line layout)
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    guestName.isEmpty ? '—' : guestName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (guestPhone.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.phone_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 3.5),
                  Flexible(
                    flex: 0,
                    child: Text(
                      guestPhone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),

            // Row 3: Date, Time, Area & Table chips (structured, never breaks mid-label)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildInfoChip(
                  icon: Icons.calendar_today_rounded,
                  text: '${r['reservation_date']} • ${r['reservation_time']}',
                  iconColor: AppColors.primaryDark,
                  bold: true,
                ),
                if (rawAreaName.isNotEmpty)
                  _buildInfoChip(
                    icon: Icons.place_outlined,
                    text: td(rawAreaName),
                    iconColor: AppColors.info,
                    bgColor: AppColors.infoBg.withValues(alpha: 0.55),
                    textColor: AppColors.textPrimary,
                  ),
                if (rawTableName.isNotEmpty)
                  _buildInfoChip(
                    icon: Icons.table_restaurant_outlined,
                    text: td(rawTableName.startsWith('Bàn') ||
                            rawTableName.startsWith('Phòng')
                        ? rawTableName
                        : '${tr('Tisch', 'Table', 'Bàn')} $rawTableName'),
                    iconColor: AppColors.primaryDark,
                    bgColor: AppColors.primarySoft,
                    textColor: AppColors.primaryDark,
                    bold: true,
                  ),
              ],
            ),

            if (notesList.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.warningBg.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  notesList.join(' • '),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentGold,
                    height: 1.3,
                  ),
                ),
              ),
            ],

            if (items.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${tr('Vorbestellung', 'Pre-ordered', 'Món đặt trước')} (${items.length}): ' +
                      items.map((it) {
                        final m = it as Map;
                        return '${td(m['product_name'])} x${m['quantity']} (${formatMoney(m['unit_price'])})';
                      }).join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],

            if (status == 'PENDING' ||
                status == 'CONFIRMED' ||
                status == 'SEATED') ...[
              const SizedBox(height: 10),
              if (status == 'PENDING' || status == 'CONFIRMED')
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: () => _showAssignAndConfirmDialog(r),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 38),
                        ),
                        icon: const Icon(
                          Icons.event_available_rounded,
                          size: 15.5,
                        ),
                        label: Text(
                          status == 'PENDING'
                              ? tr('Tisch wählen', 'Assign', 'Duyệt & Xếp')
                              : tr('Tisch ändern', 'Reassign', 'Đổi bàn'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      flex: 5,
                      child: FilledButton.icon(
                        onPressed: () => _seatGuestToPos(r),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 38),
                        ),
                        icon: const Icon(
                          Icons.point_of_sale_rounded,
                          size: 15.5,
                        ),
                        label: Text(
                          tr('Empfangen', 'Seat → POS', 'Nhận khách'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 36,
                      height: 38,
                      child: IconButton.outlined(
                        tooltip: tr('Stornieren', 'Cancel', 'Hủy lịch'),
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => _updateStatus(resId, 'CANCELLED'),
                        icon: const Icon(Icons.close_rounded, size: 17),
                      ),
                    ),
                  ],
                )
              else if (status == 'SEATED')
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: FilledButton.tonalIcon(
                        onPressed: () => context.go(
                          _posUrlFor(areaId: rAreaId, tableId: rTableId),
                        ),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 38),
                        ),
                        icon: const Icon(
                          Icons.receipt_long_rounded,
                          size: 15.5,
                        ),
                        label: Text(
                          tr(
                            'POS ${r['seated_order_code'] ?? ''}',
                            'POS ${r['seated_order_code'] ?? ''}',
                            'Đơn ${r['seated_order_code'] ?? 'POS'}',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        onPressed: () => _updateStatus(resId, 'COMPLETED'),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 38),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 15.5),
                        label: Text(
                          tr('Erledigt', 'Complete', 'Hoàn tất'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      );
    }

    // Desktop / Tablet card layout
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
                '📅 ${r['reservation_date']}  •  🕒 ${r['reservation_time']}  •  👥 ${r['party_size']} ${tr('Gäste', 'guests', 'khách')}',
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
            '${tr('Gast', 'Guest', 'Khách')}: $guestName  |  ${tr('Tel.', 'Tel', 'SĐT')}: $guestPhone'
            '${rawAreaName.isNotEmpty ? '  |  ${tr('Bereich', 'Area', 'Khu vực')}: ${td(rawAreaName)}' : ''}'
            '${rawTableName.isNotEmpty ? '  |  ${tr('Tisch', 'Table', 'Bàn')}: ${td(rawTableName)}' : ''}',
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (notesList.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                notesList.join(' • '),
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
                  '${tr('Vorbestellung', 'Pre-ordered', 'Món đặt trước')} (${items.length}): ' +
                      items.map((it) {
                        final m = it as Map;
                        return '${td(m['product_name'])} x${m['quantity']} (${formatMoney(m['unit_price'])})';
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
                  onPressed: () => _showAssignAndConfirmDialog(r),
                  icon: const Icon(Icons.event_available_rounded, size: 17),
                  label: Text(
                    status == 'PENDING'
                        ? tr(
                            'Bestätigen & Tisch',
                            'Confirm & Assign',
                            'Duyệt & Xếp bàn',
                          )
                        : tr('Tisch ändern', 'Change Table', 'Đổi bàn xếp'),
                  ),
                ),
              if (status == 'PENDING' || status == 'CONFIRMED')
                FilledButton.icon(
                  onPressed: () => _seatGuestToPos(r),
                  icon: const Icon(Icons.point_of_sale_rounded, size: 17),
                  label: Text(
                    tr(
                      'Empfangen → POS öffnen',
                      'Seat Guest → Open POS',
                      'Nhận khách → Mở POS',
                    ),
                  ),
                ),
              if (status == 'SEATED') ...[
                FilledButton.tonalIcon(
                  onPressed: () => context.go(
                    _posUrlFor(areaId: rAreaId, tableId: rTableId),
                  ),
                  icon: const Icon(Icons.receipt_long_rounded, size: 17),
                  label: Text(
                    tr(
                      'POS-Bon ${r['seated_order_code'] ?? ''} öffnen',
                      'Open POS ${r['seated_order_code'] ?? ''}',
                      'Mở đơn POS ${r['seated_order_code'] ?? ''}',
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _updateStatus(resId, 'COMPLETED'),
                  child: Text(
                    tr(
                      'Als erledigt markieren',
                      'Mark Completed',
                      'Đánh dấu Hoàn tất',
                    ),
                  ),
                ),
              ],
              if (status == 'PENDING' || status == 'CONFIRMED')
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: () => _updateStatus(resId, 'CANCELLED'),
                  child: Text(tr('Stornieren', 'Cancel', 'Hủy lịch')),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    final statusOpts = _statusOptions();
    final isTodayActive = _dateFilter.isNotEmpty;

    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Compact single-row mobile header + action buttons
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                tr(
                                  'Empfang & Reservierungen',
                                  'Host & Reservations',
                                  'Đặt bàn & Đón khách',
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '${_reservations.length}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: IconButton.filledTonal(
                          tooltip: td('Làm mới'),
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _loadData,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        height: 36,
                        child: FilledButton.icon(
                          onPressed: _showCreateDialog,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 0,
                            ),
                            minimumSize: const Size(0, 36),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: Text(
                            tr('Neu', 'New', 'Đặt bàn'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 2. Compact 4-KPI summary strip (1-tap filterable!)
                  Row(
                    children: [
                      _mobileMiniKpiTile(
                        label: tr('Offen', 'Pending', 'Chờ duyệt'),
                        value: _summary['pending'],
                        color: AppColors.warning,
                        softBg: AppColors.warningBg,
                        active: _statusFilter == 'PENDING',
                        onTap: () => _toggleKpiStatus('PENDING'),
                      ),
                      const SizedBox(width: 6),
                      _mobileMiniKpiTile(
                        label: tr('Reserviert', 'Reserved', 'Đã giữ'),
                        value: _summary['confirmed'],
                        color: AppColors.info,
                        softBg: AppColors.infoBg,
                        active: _statusFilter == 'CONFIRMED',
                        onTap: () => _toggleKpiStatus('CONFIRMED'),
                      ),
                      const SizedBox(width: 6),
                      _mobileMiniKpiTile(
                        label: tr('Am Tisch', 'Seated', 'Đang ngồi'),
                        value: _summary['seated'],
                        color: AppColors.success,
                        softBg: AppColors.successBg,
                        active: _statusFilter == 'SEATED',
                        onTap: () => _toggleKpiStatus('SEATED'),
                      ),
                      const SizedBox(width: 6),
                      _mobileMiniKpiTile(
                        label: tr('Heute', 'Today', 'Hôm nay'),
                        value: _summary['today_active'],
                        color: AppColors.primaryDark,
                        softBg: AppColors.primarySoft,
                        active: isTodayActive,
                        onTap: _toggleTodayFilter,
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),

                  // 3. Compact search bar
                  _buildSearchField(isMobile: true),
                  const SizedBox(height: 8),

                  // 4. Area picker + Date toggle on ONE balanced row
                  Row(
                    children: [
                      if (_areas.isNotEmpty) ...[
                        Expanded(
                          child: AppFilterPicker<int?>(
                            title: tr(
                              'Nach Bereich filtern',
                              'Filter by area',
                              'Lọc theo khu vực đặt bàn',
                            ),
                            prefixLabel: null,
                            icon: Icons.map_outlined,
                            scrollableDesktop: false,
                            value: _areaFilterId,
                            options: <AppFilterOption<int?>>[
                              AppFilterOption<int?>(
                                value: null,
                                label: tr(
                                  'Alle Bereiche',
                                  'All Areas',
                                  'Tất cả khu vực',
                                ),
                              ),
                              for (final a in _areas)
                                AppFilterOption<int?>(
                                  value: _areaIdOf(a),
                                  label: td(a['area_name']),
                                ),
                            ],
                            onChanged: (nextArea) {
                              setState(() => _areaFilterId = nextArea);
                              _loadData();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Material(
                        color: isTodayActive
                            ? AppColors.primarySoft
                            : AppColors.surface,
                        borderRadius: AppRadius.pillAll,
                        child: InkWell(
                          onTap: _toggleTodayFilter,
                          borderRadius: AppRadius.pillAll,
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.pillAll,
                              border: Border.all(
                                color: isTodayActive
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: isTodayActive ? 1.4 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.today_rounded,
                                  size: 16,
                                  color: isTodayActive
                                      ? AppColors.primaryDark
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isTodayActive
                                      ? tr('Heute', 'Today', 'Hôm nay')
                                      : tr('Alle Tage', 'All Dates', 'Mọi ngày'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isTodayActive
                                        ? AppColors.primaryDark
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // 5. Single-row horizontal status filter chips (no 3-row wrapping!)
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: statusOpts.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final st = statusOpts[i];
                        final selected = _statusFilter == st[0];
                        return ChoiceChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(
                            st[1],
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) {
                            setState(() => _statusFilter = st[0]);
                            _loadData();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    '${tr('Fehler', 'Error', 'Lỗi')}: $_error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          else if (_reservations.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    tr(
                      'Keine Reservierungen für den aktuellen Filter gefunden.',
                      'No reservations match the current filter.',
                      'Chưa có lịch đặt bàn nào khớp với bộ lọc hiện tại.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
              sliver: SliverList.separated(
                itemCount: _reservations.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _buildReservationCard(
                  _reservations[index],
                  isMobile: true,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    if (isMobile) {
      return _buildMobileLayout(context);
    }

    final statusOpts = _statusOptions();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Desktop Header Row
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      'Tischreservierungen & Gästeempfang',
                      'Reservations & Host Desk',
                      'Quản lý Đặt bàn & Đón khách',
                    ),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    tr(
                      'Echtzeit-Synchronisation von der Gäste-Website zu Empfang & Kasse (POS)',
                      'Real-time sync from Customer Website to Reception & POS',
                      'Đồng bộ thời gian thực từ Customer Website sang Lễ tân & Quầy POS',
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: td('Làm mới'),
                    onPressed: () => _loadData(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: _showCreateDialog,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      tr(
                        'Neue Reservierung',
                        'New Reservation',
                        'Đặt bàn mới',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Desktop Summary Strip
          Row(
            children: [
              _desktopKpiChip(
                tr('Ausstehend', 'Pending', 'Chờ xác nhận'),
                _summary['pending'],
                AppColors.warning,
                active: _statusFilter == 'PENDING',
                onTap: () => _toggleKpiStatus('PENDING'),
              ),
              const SizedBox(width: 12),
              _desktopKpiChip(
                tr('Reserviert', 'Reserved', 'Đã giữ bàn'),
                _summary['confirmed'],
                AppColors.info,
                active: _statusFilter == 'CONFIRMED',
                onTap: () => _toggleKpiStatus('CONFIRMED'),
              ),
              const SizedBox(width: 12),
              _desktopKpiChip(
                tr('Am Tisch (POS)', 'Seated POS', 'Đang ngồi POS'),
                _summary['seated'],
                AppColors.success,
                active: _statusFilter == 'SEATED',
                onTap: () => _toggleKpiStatus('SEATED'),
              ),
              const SizedBox(width: 12),
              _desktopKpiChip(
                tr('Heute aktiv', 'Active Today', 'Lịch hôm nay'),
                _summary['today_active'],
                AppColors.primary,
                active: _dateFilter.isNotEmpty,
                onTap: _toggleTodayFilter,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Desktop Filter Bar
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 270,
                child: _buildSearchField(isMobile: false),
              ),
              for (final st in statusOpts)
                ChoiceChip(
                  label: Text(st[1]),
                  selected: _statusFilter == st[0],
                  onSelected: (_) {
                    setState(() => _statusFilter = st[0]);
                    _loadData();
                  },
                ),
              FilterChip(
                label: Text(
                  _dateFilter.isEmpty
                      ? tr('Alle Tage', 'All Dates', 'Mọi ngày')
                      : tr(
                          'Heute ($_dateFilter)',
                          'Today ($_dateFilter)',
                          'Hôm nay ($_dateFilter)',
                        ),
                ),
                selected: _dateFilter.isNotEmpty,
                onSelected: (_) => _toggleTodayFilter(),
              ),
              if (_areas.isNotEmpty)
                AppFilterPicker<int?>(
                  title: tr(
                    'Nach Bereich filtern',
                    'Filter by area',
                    'Lọc theo khu vực đặt bàn',
                  ),
                  prefixLabel: td('Khu vực'),
                  icon: Icons.map_outlined,
                  scrollableDesktop: false,
                  value: _areaFilterId,
                  options: <AppFilterOption<int?>>[
                    AppFilterOption<int?>(
                      value: null,
                      label: tr('Alle Bereiche', 'All Areas', 'Tất cả khu vực'),
                    ),
                    for (final a in _areas)
                      AppFilterOption<int?>(
                        value: _areaIdOf(a),
                        label: td(a['area_name']),
                      ),
                  ],
                  onChanged: (nextArea) {
                    setState(() => _areaFilterId = nextArea);
                    _loadData();
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Desktop List Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Text(
                          '${tr('Fehler', 'Error', 'Lỗi')}: $_error',
                        ),
                      )
                    : _reservations.isEmpty
                        ? Center(
                            child: Text(
                              tr(
                                'Keine Reservierungen für den aktuellen Filter gefunden.',
                                'No reservations match the current filter.',
                                'Chưa có lịch đặt bàn nào khớp với bộ lọc hiện tại.',
                              ),
                              style: const TextStyle(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _reservations.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) =>
                                _buildReservationCard(
                              _reservations[index],
                              isMobile: false,
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
