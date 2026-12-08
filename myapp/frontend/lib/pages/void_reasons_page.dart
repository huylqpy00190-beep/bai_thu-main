import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_i18n.dart';
import '../core/app_theme.dart';
import '../core/realtime_sync.dart';
import '../widgets/common/app_ui.dart';

class VoidReasonsPage extends StatefulWidget {
  const VoidReasonsPage({super.key});

  @override
  State<VoidReasonsPage> createState() => _VoidReasonsPageState();
}

class _VoidReasonsPageState extends State<VoidReasonsPage> {
  static const int _rowsPerPage = 15;

  List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];
  bool loading = true;
  String? error;
  int _currentPage = 0;
  String _entityFilter = 'ALL';
  int? _busyTrashId;
  final TextEditingController search = TextEditingController();
  StreamSubscription<Map<String, dynamic>>? _syncSub;

  static const List<AppFilterOption<String>> _entityOptions =
      <AppFilterOption<String>>[
        AppFilterOption<String>(value: 'ALL', label: 'Tất cả phân hệ'),
        AppFilterOption<String>(value: 'products', label: 'Mặt hàng'),
        AppFilterOption<String>(value: 'categories', label: 'Nhóm hàng'),
        AppFilterOption<String>(value: 'tables', label: 'Quản lý bàn'),
        AppFilterOption<String>(value: 'areas', label: 'Khu vực'),
        AppFilterOption<String>(value: 'tax-rates', label: 'Loại thuế'),
        AppFilterOption<String>(value: 'spices', label: 'Gia vị'),
        AppFilterOption<String>(value: 'item-notes', label: 'Ghi chú món ăn'),
        AppFilterOption<String>(value: 'happy-hours', label: 'Giờ vàng'),
        AppFilterOption<String>(value: 'customers', label: 'Khách hàng'),
        AppFilterOption<String>(value: 'coupons', label: 'Mã giảm giá'),
        AppFilterOption<String>(
          value: 'payment-methods',
          label: 'Hình thức thanh toán',
        ),
        AppFilterOption<String>(value: 'devices', label: 'Thiết bị'),
      ];

  @override
  void initState() {
    super.initState();
    load();
    _syncSub = RealtimeSync.instance.listen((_) {
      if (mounted && !loading && _busyTrashId == null) {
        load(silent: true);
      }
    });
  }

  final ScrollController _hTrashScrollCtrl = ScrollController();
  final ScrollController _vTrashScrollCtrl = ScrollController();

  @override
  void dispose() {
    _syncSub?.cancel();
    search.dispose();
    _hTrashScrollCtrl.dispose();
    _vTrashScrollCtrl.dispose();
    super.dispose();
  }

  void _notify(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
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

  Future<void> load({bool silent = false}) async {
    if (mounted && !silent) setState(() => loading = true);
    try {
      final dynamic res = await Api.get('/void-reasons');
      final List<dynamic> rawList = res is List<dynamic> ? res : <dynamic>[];
      rows = rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (Map<dynamic, dynamic> item) => item.map(
              (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
            ),
          )
          .toList();
      error = null;
      if (!silent) _currentPage = 0;
    } catch (e) {
      if (!silent) error = '$e';
    }
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>> get _filteredRows {
    final String q = search.text.trim().toLowerCase();
    return rows.where((Map<String, dynamic> r) {
      if (_entityFilter != 'ALL' &&
          '${r['entity_path'] ?? ''}' != _entityFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      final String title = '${r['record_title'] ?? ''}'.toLowerCase();
      final String reason = '${r['reason'] ?? ''}'.toLowerCase();
      final String label = '${r['entity_label'] ?? ''}'.toLowerCase();
      final String idStr = '${r['entity_id'] ?? ''}';
      return title.contains(q) ||
          reason.contains(q) ||
          label.contains(q) ||
          idStr.contains(q);
    }).toList();
  }

  String _formatDateTime(Object? raw) {
    final String s = '${raw ?? ''}'.trim();
    if (s.isEmpty) return '—';
    final DateTime? dt = DateTime.tryParse(s)?.toLocal();
    if (dt == null) return s;
    final String d = dt.day.toString().padLeft(2, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} $hh:$mm';
  }

  Future<void> _restoreRecord(Map<String, dynamic> row) async {
    final int? tid = int.tryParse('${row['trash_id'] ?? row['id'] ?? ''}');
    if (tid == null || _busyTrashId != null) return;

    setState(() => _busyTrashId = tid);
    try {
      final dynamic res = await Api.post('/void-reasons/$tid/restore', <String, dynamic>{});
      final String msg = (res is Map && res['message'] != null)
          ? '${res['message']}'
          : 'Đã hoàn lại "${row['record_title']}" thành công';
      _notify(msg);
      await load();
    } catch (e) {
      _notify('$e', isError: true);
    } finally {
      if (mounted) setState(() => _busyTrashId = null);
    }
  }

  Future<void> _confirmAndDeleteForever(Map<String, dynamic> row) async {
    final int? tid = int.tryParse('${row['trash_id'] ?? row['id'] ?? ''}');
    if (tid == null || _busyTrashId != null) return;

    setState(() => _busyTrashId = tid);
    List<Map<String, dynamic>> relations = <Map<String, dynamic>>[];
    try {
      final dynamic relRes = await Api.get('/void-reasons/$tid/relations');
      if (relRes is Map && relRes['relations'] is List) {
        relations = (relRes['relations'] as List)
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (Map<dynamic, dynamic> e) => e.map(
                (dynamic k, dynamic v) => MapEntry<String, dynamic>('$k', v),
              ),
            )
            .toList();
      }
    } catch (e) {
      if (mounted) setState(() => _busyTrashId = null);
      _notify('Không kiểm tra được liên kết dữ liệu: $e', isError: true);
      return;
    }
    if (mounted) setState(() => _busyTrashId = null);
    if (!mounted) return;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PermanentDeleteRelationDialog(
        row: row,
        relations: relations,
        onConfirmDelete: () async {
          await Api.delete('/void-reasons/$tid');
        },
      ),
    );

    if (confirmed != true || !mounted) return;
    _notify(
      'Đã xóa vĩnh viễn ${row['entity_label'] ?? 'bản ghi'} "${row['record_title'] ?? ''}"',
    );
    await load();
  }

  Widget _buildActionButtons(Map<String, dynamic> row, {bool compact = false}) {
    final int? tid = int.tryParse('${row['trash_id'] ?? row['id'] ?? ''}');
    final bool isBusy = tid != null && _busyTrashId == tid;

    final List<Widget> buttons = <Widget>[
      OutlinedButton.icon(
        onPressed: isBusy ? null : () => _restoreRecord(row),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          backgroundColor: AppColors.primarySoft,
          side: const BorderSide(color: AppColors.primary),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: isBusy
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.settings_backup_restore_rounded, size: 16),
        label: const Text(
          'Hoàn lại',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ),
      ElevatedButton.icon(
        onPressed: isBusy ? null : () => _confirmAndDeleteForever(row),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.danger,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: const Icon(Icons.delete_forever_rounded, size: 16),
        label: const Text(
          'Xóa luôn',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
        ),
      ),
    ];

    if (compact) {
      return Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: buttons,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        buttons[0],
        const SizedBox(width: 8),
        buttons[1],
      ],
    );
  }

  Widget _buildMobileCard(Map<String, dynamic> row) {
    final String entityLabel = '${row['entity_label'] ?? 'Danh mục'}';
    final String recordTitle = '${row['record_title'] ?? 'Bản ghi'}';
    final String entityId = '${row['entity_id'] ?? ''}';
    final String reason = '${row['reason'] ?? '—'}';
    final String deletedBy = '${row['deleted_by_name'] ?? 'Quản trị viên'}';
    final String deletedAt = _formatDateTime(row['deleted_at']);
    final String details = '${row['details_summary'] ?? ''}'.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppStatusChip(
                label: entityLabel,
                color: AppColors.primaryDark,
                backgroundColor: AppColors.primarySoft,
              ),
              const Spacer(),
              AppStatusChip.count('Mã gốc #$entityId'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            recordTitle,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (details.isNotEmpty) ...<Widget>[
            const SizedBox(height: 3),
            Text(
              details,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.notes_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Lý do xóa: $reason',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$deletedBy • $deletedAt',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: _buildActionButtons(row, compact: true),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> visibleRows = _filteredRows;
    final bool hasFilter =
        search.text.trim().isNotEmpty || _entityFilter != 'ALL';
    final bool isMobile = AppBreakpoints.isMobile(context);

    final int totalPages = visibleRows.isEmpty
        ? 1
        : ((visibleRows.length - 1) ~/ _rowsPerPage) + 1;
    final int safePage = _currentPage.clamp(0, totalPages - 1);
    final List<Map<String, dynamic>> pageRows = visibleRows
        .skip(safePage * _rowsPerPage)
        .take(_rowsPerPage)
        .toList();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool useScrollLayout = isMobile || box.maxHeight < 560;
        final double pad = AppSpacing.pagePaddingFor(box.maxWidth).left;

        final List<Widget> topChildren = <Widget>[
          AppPageHeader(
            title: td('Lý do xóa/trả'),
            subtitle: tr(
              'Gelöschte Einträge mit Grund verwalten — Wiederherstellen oder endgültig löschen.',
              'Archive deleted records with reasons — restore or permanently delete.',
              'Lưu trữ các mục đã xóa kèm lý do — hỗ trợ Hoàn lại về danh mục cũ hoặc kiểm tra liên kết để Xóa luôn.',
            ),
            icon: Icons.undo_rounded,
            hideTitleOnMobile: true,
          ),
          const SizedBox(height: AppSpacing.md),
          AppActionBar(
            searchController: search,
            searchHint: 'Tìm theo tên mục đã xóa, phân hệ hoặc lý do xóa...',
            onSearchChanged: (_) => setState(() => _currentPage = 0),
            onSearchSubmitted: (_) => load(),
            countLabel: hasFilter
                ? 'Đang hiển thị ${visibleRows.length} / ${rows.length} mục đã xóa'
                : 'Đang hiển thị ${visibleRows.length} mục đã xóa',
            onRefresh: load,
            refreshing: loading,
            onAdd: null, // Đã bỏ nút Thêm mới theo đúng nghiệp vụ thùng rác xóa/trả
            filters: <Widget>[
              AppFilterPicker<String>(
                title: 'Lọc theo phân hệ đã xóa',
                prefixLabel: 'Phân hệ',
                icon: Icons.layers_outlined,
                value: _entityFilter,
                options: _entityOptions,
                onChanged: (String next) => setState(() {
                  _entityFilter = next;
                  _currentPage = 0;
                }),
              ),
            ],
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md - 4),
            AppErrorState(message: error!, onRetry: load, compact: true),
          ],
          const SizedBox(height: AppSpacing.md - 2),
        ];

        Widget buildEmpty() {
          return AppEmptyState(
            icon: hasFilter ? Icons.search_off_rounded : Icons.undo_rounded,
            title: hasFilter
                ? 'Không tìm thấy mục đã xóa phù hợp'
                : 'Chưa có mục nào bị xóa',
            subtitle: hasFilter
                ? 'Thử đổi từ khóa tìm kiếm hoặc chọn "Tất cả phân hệ".'
                : 'Khi bạn xóa Mặt hàng, Nhóm hàng, Bàn ăn, Ghi chú món... và nhập lý do, bản ghi sẽ tự động chuyển vào đây để bạn Hoàn lại hoặc Xóa luôn.',
            actionLabel: hasFilter ? 'Xóa bộ lọc' : null,
            actionIcon: hasFilter ? Icons.filter_alt_off_rounded : null,
            secondaryAction: true,
            onAction: hasFilter
                ? () => setState(() {
                      search.clear();
                      _entityFilter = 'ALL';
                      _currentPage = 0;
                    })
                : null,
          );
        }

        Widget buildDesktopTable() {
          final double tableMinWidth = (box.maxWidth - pad * 2 - 4).clamp(
            680.0,
            2400.0,
          );
          return Scrollbar(
            controller: _hTrashScrollCtrl,
            thumbVisibility: true,
            notificationPredicate: (ScrollNotification n) =>
                n.metrics.axis == Axis.horizontal,
            child: SingleChildScrollView(
              controller: _hTrashScrollCtrl,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 10),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: tableMinWidth),
                child: DataTable(
                  columnSpacing: 16,
                  horizontalMargin: 16,
                  headingRowColor: WidgetStateProperty.all(AppColors.surfaceAlt),
                  headingRowHeight: 48,
                  dataRowMinHeight: 58,
                  dataRowMaxHeight: 94,
                columns: const <DataColumn>[
                  DataColumn(
                    label: Text(
                      'Phân hệ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Mục đã xóa',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Lý do xóa',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Thời gian & Người xóa',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Thao tác',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                rows: <DataRow>[
                  for (final Map<String, dynamic> r in pageRows)
                    DataRow(
                      cells: <DataCell>[
                        DataCell(
                          AppStatusChip(
                            label: '${r['entity_label'] ?? 'Danh mục'}',
                            color: AppColors.primaryDark,
                            backgroundColor: AppColors.primarySoft,
                          ),
                        ),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 250),
                            child: Tooltip(
                              message: [
                                '${r['record_title'] ?? ''}',
                                'Mã gốc #${r['entity_id'] ?? ''}',
                                if ('${r['details_summary'] ?? ''}'
                                    .trim()
                                    .isNotEmpty)
                                  '${r['details_summary']}',
                              ].join(' • '),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    '${r['record_title'] ?? ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      'Mã gốc #${r['entity_id'] ?? ''}',
                                      if ('${r['details_summary'] ?? ''}'
                                          .trim()
                                          .isNotEmpty)
                                        '${r['details_summary']}',
                                    ].join(' • '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 260),
                            child: Tooltip(
                              message: '${r['reason'] ?? '—'}',
                              child: Text(
                                '${r['reason'] ?? '—'}',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _formatDateTime(r['deleted_at']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${r['deleted_by_name'] ?? 'Quản trị viên'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(_buildActionButtons(r)),
                      ],
                    ),
                ],
              ),
            ),
            ),
          );
        }

        Widget buildPaginationBar() {
          if (totalPages <= 1) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                IconButton(
                  onPressed: safePage > 0
                      ? () => setState(() => _currentPage = safePage - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  'Trang ${safePage + 1} / $totalPages',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                IconButton(
                  onPressed: safePage < totalPages - 1
                      ? () => setState(() => _currentPage = safePage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          );
        }

        if (useScrollLayout) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ...topChildren,
                if (loading)
                  const Card(
                    child: SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (visibleRows.isEmpty)
                  Card(child: buildEmpty())
                else if (isMobile)
                  Column(
                    children: <Widget>[
                      for (final Map<String, dynamic> r in pageRows)
                        _buildMobileCard(r),
                    ],
                  )
                else
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: buildDesktopTable(),
                  ),
                buildPaginationBar(),
              ],
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...topChildren,
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : visibleRows.isEmpty
                          ? buildEmpty()
                          : Scrollbar(
                              controller: _vTrashScrollCtrl,
                              thumbVisibility: true,
                              child: SingleChildScrollView(
                                controller: _vTrashScrollCtrl,
                                child: buildDesktopTable(),
                              ),
                            ),
                ),
              ),
              buildPaginationBar(),
            ],
          ),
        );
      },
    );
  }
}

class _PermanentDeleteRelationDialog extends StatefulWidget {
  final Map<String, dynamic> row;
  final List<Map<String, dynamic>> relations;
  final Future<void> Function() onConfirmDelete;

  const _PermanentDeleteRelationDialog({
    required this.row,
    required this.relations,
    required this.onConfirmDelete,
  });

  @override
  State<_PermanentDeleteRelationDialog> createState() =>
      _PermanentDeleteRelationDialogState();
}

class _PermanentDeleteRelationDialogState
    extends State<_PermanentDeleteRelationDialog> {
  final ScrollController _scrollCtrl = ScrollController();
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      await widget.onConfirmDelete();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String entityLabel = '${widget.row['entity_label'] ?? 'Bản ghi'}';
    final String recordTitle = '${widget.row['record_title'] ?? ''}';
    final String entityId = '${widget.row['entity_id'] ?? ''}';
    final bool hasLinks = widget.relations.isNotEmpty;
    final media = MediaQuery.of(context);
    final maxH =
        (media.size.height -
                media.viewInsets.bottom -
                media.padding.top -
                media.padding.bottom -
                28)
            .clamp(220.0, media.size.height * 0.9);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 500, maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.danger,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Xác nhận xóa luôn',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$entityLabel: $recordTitle (Mã gốc #$entityId)',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: Scrollbar(
                  controller: _scrollCtrl,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    primary: false,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: hasLinks
                                ? AppColors.warningBg
                                : AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: hasLinks
                                  ? AppColors.warning.withValues(alpha: 0.45)
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    hasLinks
                                        ? Icons.account_tree_outlined
                                        : Icons.link_off_rounded,
                                    size: 18,
                                    color: hasLinks
                                        ? AppColors.warning
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      hasLinks
                                          ? 'Mục này đang liên kết với (${widget.relations.length}):'
                                          : 'Kiểm tra liên kết dữ liệu:',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: hasLinks
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (!hasLinks)
                                const Text(
                                  '• Bản ghi này hiện không liên kết với dữ liệu nào khác trong hệ thống.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                    height: 1.4,
                                  ),
                                )
                              else
                                for (final Map<String, dynamic> rel
                                    in widget.relations)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '• ${rel['label'] ?? ''}',
                                          style: const TextStyle(
                                            fontSize: 13.2,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if ('${rel['samples'] ?? ''}'
                                            .trim()
                                            .isNotEmpty) ...<Widget>[
                                          const SizedBox(height: 2),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: 12,
                                            ),
                                            child: Text(
                                              'Ví dụ: ${rel['samples']}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if ('${rel['impact'] ?? ''}'
                                            .trim()
                                            .isNotEmpty) ...<Widget>[
                                          const SizedBox(height: 2),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              left: 12,
                                            ),
                                            child: Text(
                                              '→ ${rel['impact']}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Bạn có chắc chắn muốn xóa vĩnh viễn mục này không? Sau khi xóa sẽ không thể hoàn lại.',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.45,
                          ),
                        ),
                        if (_errorText != null) ...<Widget>[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.dangerBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _errorText!,
                              style: const TextStyle(
                                color: AppColors.danger,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: _submitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Hủy'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white,
                    ),
                    icon: _submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.delete_forever_rounded, size: 18),
                    label: const Text('Xóa'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
