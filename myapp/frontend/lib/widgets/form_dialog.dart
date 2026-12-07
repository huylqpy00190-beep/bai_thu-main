import 'package:flutter/material.dart';
import '../core/app_theme.dart';

class FormDialogShell extends StatefulWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;
  final VoidCallback onCancel;
  final VoidCallback? onSubmit;
  final String cancelLabel;
  final String submitLabel;
  final double maxWidth;
  final bool isDanger;
  final bool isSubmitting;
  final String? errorText;

  const FormDialogShell({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.edit_note_rounded,
    required this.child,
    required this.onCancel,
    required this.onSubmit,
    this.cancelLabel = 'Hủy',
    this.submitLabel = 'Lưu thay đổi',
    this.maxWidth = 520,
    this.isDanger = false,
    this.isSubmitting = false,
    this.errorText,
  });

  @override
  State<FormDialogShell> createState() => _FormDialogShellState();
}

class _FormDialogShellState extends State<FormDialogShell> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = widget.isDanger ? AppColors.danger : AppColors.primary;
    final accentBg =
        widget.isDanger ? AppColors.dangerBg : AppColors.primarySoft;
    final media = MediaQuery.of(context);
    final isMobile = AppBreakpoints.isMobileWidth(media.size.width);
    final keyboardInset = media.viewInsets.bottom;
    final safeVertical = media.padding.top + media.padding.bottom;
    final availableHeight =
        (media.size.height - keyboardInset - safeVertical - (isMobile ? 20 : 48))
            .clamp(200.0, media.size.height * 0.9);

    return PopScope(
      canPop: !widget.isSubmitting,
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md - 4 : AppSpacing.lg,
          vertical: isMobile ? AppSpacing.sm + 2 : AppSpacing.lg,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.maxWidth,
            maxHeight: availableHeight,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? AppSpacing.md + 2 : AppSpacing.lg - 2,
                  isMobile ? AppSpacing.md : AppSpacing.lg - 4,
                  AppSpacing.sm + 2,
                  isMobile ? AppSpacing.md - 2 : AppSpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: isMobile ? 40 : 44,
                      height: isMobile ? 40 : 44,
                      decoration: BoxDecoration(
                        color: accentBg,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(
                        widget.icon,
                        color: accentColor,
                        size: isMobile ? 20 : 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md - 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.sectionTitle.copyWith(
                              fontSize: isMobile ? 16.5 : 18,
                            ),
                          ),
                          if (widget.subtitle != null &&
                              widget.subtitle!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Đóng',
                      onPressed: widget.isSubmitting
                          ? null
                          : () {
                              FocusScope.of(context).unfocus();
                              widget.onCancel();
                            },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    primary: false,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.all(
                      isMobile ? AppSpacing.md : AppSpacing.lg - 2,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.errorText != null &&
                            widget.errorText!.trim().isNotEmpty) ...[
                          Container(
                            margin:
                                const EdgeInsets.only(bottom: AppSpacing.md),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.dangerBg,
                              borderRadius: AppRadius.mdAll,
                              border: Border.all(
                                color: AppColors.danger.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 1),
                                  child: Icon(
                                    Icons.error_outline_rounded,
                                    color: AppColors.danger,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    widget.errorText!,
                                    style: AppTextStyles.body.copyWith(
                                      color: AppColors.danger,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        widget.child,
                      ],
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? AppSpacing.md : AppSpacing.md + 2,
                  vertical: isMobile ? AppSpacing.sm + 2 : AppSpacing.md - 2,
                ),
                child: isMobile
                    ? Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(
                                  0,
                                  AppSpacing.minTouchTarget,
                                ),
                              ),
                              onPressed: widget.isSubmitting
                                  ? null
                                  : () {
                                      FocusScope.of(context).unfocus();
                                      widget.onCancel();
                                    },
                              child: Text(widget.cancelLabel),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm + 2),
                          Expanded(
                            flex: 2,
                            child: _buildSubmitButton(),
                          ),
                        ],
                      )
                    : Wrap(
                        spacing: AppSpacing.sm + 2,
                        runSpacing: AppSpacing.sm + 2,
                        alignment: WrapAlignment.end,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(
                                88,
                                AppSpacing.minTouchTarget,
                              ),
                            ),
                            onPressed: widget.isSubmitting
                                ? null
                                : () {
                                    FocusScope.of(context).unfocus();
                                    widget.onCancel();
                                  },
                            child: Text(widget.cancelLabel),
                          ),
                          _buildSubmitButton(),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Builder(
      builder: (context) => FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(124, AppSpacing.minTouchTarget),
          backgroundColor:
              widget.isDanger ? AppColors.danger : AppColors.primary,
          foregroundColor: Colors.white,
        ),
        onPressed: (widget.isSubmitting || widget.onSubmit == null)
            ? null
            : () {
                FocusScope.of(context).unfocus();
                widget.onSubmit!();
              },
        icon: widget.isSubmitting
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Icon(
                widget.isDanger
                    ? Icons.delete_outline_rounded
                    : Icons.check_circle_outline_rounded,
                size: 18,
              ),
        label: Text(
          widget.isSubmitting ? 'Đang xử lý...' : widget.submitLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

Future<Map<String, String>?> showDataForm(
  BuildContext context, {
  required String title,
  required Map<String, String> fields,
  Map<String, String> initial = const {},
  IconData icon = Icons.edit_note_rounded,
  String? subtitle,
  String submitLabel = 'Lưu thay đổi',
}) {
  return showDialog<Map<String, String>>(
    context: context,
    builder: (_) => _SimpleDataFormDialog(
      title: title,
      fields: fields,
      initial: initial,
      icon: icon,
      subtitle: subtitle,
      submitLabel: submitLabel,
    ),
  );
}

class _SimpleDataFormDialog extends StatefulWidget {
  final String title;
  final Map<String, String> fields;
  final Map<String, String> initial;
  final IconData icon;
  final String? subtitle;
  final String submitLabel;

  const _SimpleDataFormDialog({
    required this.title,
    required this.fields,
    required this.initial,
    required this.icon,
    required this.subtitle,
    required this.submitLabel,
  });

  @override
  State<_SimpleDataFormDialog> createState() => _SimpleDataFormDialogState();
}

class _SimpleDataFormDialogState extends State<_SimpleDataFormDialog> {
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final entry in widget.fields.entries)
        entry.key: TextEditingController(
          text: widget.initial[entry.key] ?? '',
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.fields.entries.toList();
    return FormDialogShell(
      title: widget.title,
      subtitle: widget.subtitle,
      icon: widget.icon,
      submitLabel: widget.submitLabel,
      onCancel: () => Navigator.of(context).pop(),
      onSubmit: () => Navigator.of(context).pop({
        for (final e in _controllers.entries) e.key: e.value.text.trim(),
      }),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controllers[entries[i].key],
              decoration: InputDecoration(labelText: entries[i].value),
            ),
          ],
        ],
      ),
    );
  }
}
