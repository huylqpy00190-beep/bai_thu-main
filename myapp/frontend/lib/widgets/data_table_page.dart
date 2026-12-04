import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class DataTablePage extends StatefulWidget {
  final List<String> columns;
  final List<Map<String, Object?>> rows;
  final ValueChanged<String>? onSearch;
  final VoidCallback? onRefresh;
  final VoidCallback? onAdd;
  final ValueChanged<Map<String, Object?>>? onEdit;
  final ValueChanged<Map<String, Object?>>? onDelete;
  final String addLabel;
  final String emptyTitle;
  final String emptySubtitle;
  final int rowsPerPage;

  const DataTablePage({
    super.key,
    required this.columns,
    required this.rows,
    this.onSearch,
    this.onRefresh,
    this.onAdd,
    this.onEdit,
    this.onDelete,
    this.addLabel = 'Thêm mới',
    this.emptyTitle = 'Chưa có dữ liệu hiển thị',
    this.emptySubtitle = 'Các bản ghi mới sẽ xuất hiện tại bảng này.',
    this.rowsPerPage = 10,
  });

  @override
  State<DataTablePage> createState() => _DataTablePageState();
}

class _DataTablePageState extends State<DataTablePage> {
  static const Color _editBlue = Color(0xFF2563EB);

  final TextEditingController search = TextEditingController();
  int _currentPage = 0;

  bool get _hasActions => widget.onEdit != null || widget.onDelete != null;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final filtered = widget.rows
        .where(
          (row) =>
              q.isEmpty ||
              row.values.any(
                (value) =>
                    value is! Widget && '$value'.toLowerCase().contains(q),
              ),
        )
        .toList();

    final totalPages = filtered.isEmpty
        ? 1
        : ((filtered.length - 1) ~/ widget.rowsPerPage) + 1;
    final safePage = _currentPage.clamp(0, totalPages - 1);
    final startIndex = safePage * widget.rowsPerPage;
    final pageRows = filtered
        .skip(startIndex)
        .take(widget.rowsPerPage)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 310),
                      child: TextField(
                        controller: search,
                        onChanged: (value) {
                          setState(() => _currentPage = 0);
                          widget.onSearch?.call(value);
                        },
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 20,
                          ),
                          hintText: 'Tìm kiếm nhanh theo từ khóa...',
                          isDense: true,
                          suffixIcon: search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Xóa từ khóa',
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    search.clear();
                                    setState(() => _currentPage = 0);
                                    widget.onSearch?.call('');
                                  },
                                ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceAlt,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        q.isEmpty
                            ? 'Đang hiển thị ${filtered.length} bản ghi'
                            : 'Hiển thị ${filtered.length} / ${widget.rows.length} bản ghi',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (widget.onRefresh != null)
                      OutlinedButton.icon(
                        onPressed: widget.onRefresh,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Làm mới'),
                      ),
                    if (widget.onAdd != null)
                      FilledButton.icon(
                        onPressed: widget.onAdd,
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: Text(widget.addLabel),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: filtered.isEmpty
                ? _buildEmptyState(hasQuery: q.isNotEmpty)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth:
                                      MediaQuery.sizeOf(context).width * 0.68,
                                ),
                                child: DataTable(
                                  headingRowColor: WidgetStateProperty.all(
                                    AppTheme.surfaceAlt,
                                  ),
                                  headingRowHeight: 48,
                                  dataRowMinHeight: 54,
                                  dataRowMaxHeight: 66,
                                  columns: [
                                    for (final column in widget.columns)
                                      DataColumn(
                                        label: Text(
                                          column,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                    if (_hasActions)
                                      const DataColumn(
                                        label: Text(
                                          'Thao tác',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                  ],
                                  rows: [
                                    for (final row in pageRows)
                                      DataRow(
                                        cells: [
                                          for (final column in widget.columns)
                                            DataCell(
                                              _renderValue(row[column]),
                                            ),
                                          if (_hasActions)
                                            DataCell(
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (widget.onEdit != null)
                                                    Tooltip(
                                                      message: 'Chỉnh sửa',
                                                      child: IconButton(
                                                        style: IconButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              _editBlue
                                                                  .withValues(
                                                            alpha: 0.1,
                                                          ),
                                                          shape:
                                                              RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              9,
                                                            ),
                                                          ),
                                                        ),
                                                        icon: const Icon(
                                                          Icons.edit_outlined,
                                                          color: _editBlue,
                                                          size: 19,
                                                        ),
                                                        onPressed: () =>
                                                            widget.onEdit!(row),
                                                      ),
                                                    ),
                                                  if (widget.onEdit != null &&
                                                      widget.onDelete != null)
                                                    const SizedBox(width: 8),
                                                  if (widget.onDelete != null)
                                                    Tooltip(
                                                      message: 'Xóa bản ghi',
                                                      child: IconButton(
                                                        style: IconButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              AppTheme.dangerBg,
                                                          shape:
                                                              RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              9,
                                                            ),
                                                          ),
                                                        ),
                                                        icon: const Icon(
                                                          Icons
                                                              .delete_outline_rounded,
                                                          color:
                                                              AppTheme.danger,
                                                          size: 19,
                                                        ),
                                                        onPressed: () => widget
                                                            .onDelete!(row),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (totalPages > 1) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Trang ${safePage + 1} / $totalPages',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 12),
                              IconButton(
                                tooltip: 'Trang trước',
                                onPressed: safePage > 0
                                    ? () => setState(
                                          () => _currentPage = safePage - 1,
                                        )
                                    : null,
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                              IconButton(
                                tooltip: 'Trang sau',
                                onPressed: safePage < totalPages - 1
                                    ? () => setState(
                                          () => _currentPage = safePage + 1,
                                        )
                                    : null,
                                icon: const Icon(Icons.chevron_right_rounded),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _renderValue(Object? cell) {
    if (cell is Widget) return cell;
    if (cell == null || '$cell'.trim().isEmpty) {
      return const Text('—', style: TextStyle(color: AppTheme.textMuted));
    }
    return Text(
      '$cell',
      style: const TextStyle(color: AppTheme.textPrimary),
    );
  }

  Widget _buildEmptyState({required bool hasQuery}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppTheme.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasQuery ? Icons.search_off_rounded : Icons.inbox_outlined,
                color: AppTheme.primary,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasQuery ? 'Không tìm thấy kết quả phù hợp' : widget.emptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasQuery
                  ? 'Hãy thử từ khóa khác hoặc xóa bộ lọc tìm kiếm hiện tại.'
                  : widget.emptySubtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
            ),
            const SizedBox(height: 16),
            if (hasQuery)
              OutlinedButton.icon(
                onPressed: () {
                  search.clear();
                  setState(() => _currentPage = 0);
                  widget.onSearch?.call('');
                },
                icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                label: const Text('Xóa từ khóa tìm kiếm'),
              )
            else if (widget.onAdd != null)
              FilledButton.icon(
                onPressed: widget.onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(widget.addLabel),
              ),
          ],
        ),
      ),
    );
  }
}
