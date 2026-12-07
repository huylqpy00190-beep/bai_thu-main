import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/app_theme.dart';
import '../core/format.dart';
import '../widgets/confirm_dialog.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  List<Map<String, dynamic>> backups = <Map<String, dynamic>>[];
  bool loading = true;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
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
            children: [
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

  String _formatBackupTime(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return formatDateTime(parsed.toLocal());
  }

  Future<void> load() async {
    if (mounted) setState(() => loading = true);
    try {
      final raw = await Api.get('/backups') as List;
      backups = raw
          .map(
            (item) => item is Map<String, dynamic>
                ? item
                : (item as Map).map((k, v) => MapEntry('$k', v)),
          )
          .toList();
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> createBackup() async {
    setState(() => busy = true);
    try {
      final res = await Api.post('/backups', <String, dynamic>{});
      final createdName = res is Map ? '${res['file'] ?? ''}' : '';
      await load();
      _notify(
        createdName.isEmpty
            ? 'Đã tạo bản sao lưu dữ liệu mới thành công!'
            : 'Đã tạo bản sao lưu "$createdName" thành công!',
      );
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> restoreBackup(String fileName) async {
    final confirmed = await confirmAction(
      context,
      title: 'Khôi phục dữ liệu từ bản sao lưu?',
      message:
          'Toàn bộ dữ liệu hiện tại của cửa hàng sẽ được ghi đè bằng tệp "$fileName". Bạn nên tạo một bản sao lưu mới trước khi thực hiện nếu cần giữ lại dữ liệu vừa phát sinh.',
      confirmLabel: 'Khôi phục ngay',
      cancelLabel: 'Hủy',
      isDanger: true,
      icon: Icons.restore_page_outlined,
    );
    if (!confirmed || !mounted) return;

    setState(() => busy = true);
    try {
      await Api.post('/backups/restore', <String, String>{'file': fileName});
      _notify('Đã khôi phục dữ liệu từ bản sao lưu "$fileName" thành công!');
      await load();
    } catch (e) {
      _notify('$e', isError: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _buildBackupRow(int i) {
    final b = backups[i];
    final fileName = '${b['file'] ?? ''}';
    final size = '${b['size'] ?? '—'}';
    final createdAt = _formatBackupTime('${b['created_at'] ?? '—'}');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.successBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.storage_rounded,
                  color: AppTheme.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          fileName,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (i == 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.successBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Mới nhất',
                              style: TextStyle(
                                color: AppTheme.success,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dung lượng: $size  •  Thời điểm tạo: $createdAt',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : () => restoreBackup(fileName),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryDark,
              side: const BorderSide(color: AppTheme.primary),
            ),
            icon: const Icon(
              Icons.settings_backup_restore_rounded,
              size: 18,
            ),
            label: const Text('Khôi phục bản này'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isMobile = MediaQuery.sizeOf(context).width < 680;

    final headerRow = Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.primarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.backup_outlined,
            color: AppTheme.primary,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sao lưu & Khôi phục Dữ liệu',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Bảo vệ an toàn dữ liệu thực đơn, đơn hàng và doanh thu của nhà hàng chỉ với 1 chạm.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );

    final createCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 14,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1. Tạo điểm sao lưu an toàn',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Mỗi lần bấm "Tạo bản sao lưu mới", hệ thống sẽ đóng gói toàn bộ cơ sở dữ liệu thành tệp .sql lưu trữ an toàn trên máy chủ. Khuyến nghị thực hiện cuối mỗi ca tối hoặc trước khi cập nhật bảng giá hàng loạt.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: (busy || loading) ? null : load,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Làm mới'),
                    ),
                    FilledButton.icon(
                      onPressed: busy ? null : createBackup,
                      icon: const Icon(
                        Icons.cloud_upload_outlined,
                        size: 19,
                      ),
                      label: Text(
                        busy ? 'Đang xử lý...' : 'Tạo bản sao lưu mới',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (busy) ...[
              const SizedBox(height: 14),
              const LinearProgressIndicator(minHeight: 3),
            ],
          ],
        ),
      ),
    );

    final listCardHeader = Container(
      color: AppTheme.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_rounded,
                color: AppTheme.primary,
                size: 20,
              ),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  '2. Danh sách các bản sao lưu hiện có',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text(
              '${backups.length} tệp sao lưu',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    final emptyBackupState = SingleChildScrollView(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppTheme.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.folder_off_outlined,
                  color: AppTheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Chưa có bản sao lưu nào được tạo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hãy tạo ngay bản sao lưu đầu tiên để bảo vệ dữ liệu cửa hàng của bạn.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: busy ? null : createBackup,
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                label: const Text('Tạo bản sao lưu mới'),
              ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final useScroll = isMobile || box.maxWidth < 680 || box.maxHeight < 780;
        if (useScroll) {
          return ListView(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            children: [
              headerRow,
              const SizedBox(height: 16),
              createCard,
              const SizedBox(height: 16),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    listCardHeader,
                    const Divider(height: 1),
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (backups.isEmpty)
                      emptyBackupState
                    else
                      for (var i = 0; i < backups.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _buildBackupRow(i),
                      ],
                  ],
                ),
              ),
            ],
          );
        }

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              headerRow,
              const SizedBox(height: 18),
              createCard,
              const SizedBox(height: 16),
              Expanded(
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      listCardHeader,
                      const Divider(height: 1),
                      Expanded(
                        child: loading
                            ? const Center(child: CircularProgressIndicator())
                            : backups.isEmpty
                                ? emptyBackupState
                                : ListView.separated(
                                    itemCount: backups.length,
                                    separatorBuilder: (_, _) =>
                                        const Divider(height: 1),
                                    itemBuilder: (_, i) => _buildBackupRow(i),
                                  ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
