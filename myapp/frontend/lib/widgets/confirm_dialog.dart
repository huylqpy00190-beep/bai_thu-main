import 'package:flutter/material.dart';
import 'common/app_confirm_dialog.dart';

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String message = 'Bạn có chắc muốn thực hiện thao tác này?',
  String confirmLabel = 'Xác nhận',
  String cancelLabel = 'Hủy',
  bool isDanger = false,
  IconData? icon,
}) {
  return AppConfirmDialog.show(
    context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    isDanger: isDanger,
    icon: icon,
  );
}
