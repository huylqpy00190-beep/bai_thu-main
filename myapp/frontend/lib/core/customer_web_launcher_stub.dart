import 'dart:io' show Platform, Process;
import 'package:flutter/services.dart';
import 'api.dart';

class CustomerWebLauncher {
  static const String _envCustomerUrl =
      String.fromEnvironment('CUSTOMER_WEB_URL');
  static const MethodChannel _channel =
      MethodChannel('app.pos/local_image_picker');

  static String resolveCustomerUrl() {
    if (_envCustomerUrl.trim().isNotEmpty) {
      return _envCustomerUrl.trim();
    }
    try {
      final Uri apiUri = Uri.parse(Api.base);
      final String scheme =
          apiUri.scheme.trim().isNotEmpty ? apiUri.scheme.trim() : 'http';
      final String host =
          apiUri.host.trim().isNotEmpty ? apiUri.host.trim() : 'localhost';
      return '$scheme://$host:8084/';
    } catch (_) {
      return 'http://localhost:8084/';
    }
  }

  static Future<bool> openCustomerWebsite() async {
    final String target = resolveCustomerUrl();

    // 1. Ưu tiên mở qua Native Channel (UIApplication.shared.open trên iOS / NSWorkspace.shared.open trên macOS)
    try {
      final bool? launched = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        <String, dynamic>{'url': target},
      );
      if (launched == true) {
        return true;
      }
    } catch (_) {}

    // 2. Dự phòng mở trình duyệt hệ thống trực tiếp trên Desktop (macOS / Windows / Linux, hữu ích cả khi Hot Reload)
    try {
      if (Platform.isMacOS) {
        final res = await Process.run('/usr/bin/open', <String>[target]);
        return res.exitCode == 0;
      }
      if (Platform.isWindows) {
        final res = await Process.run(
          'cmd',
          <String>['/c', 'start', '', target],
          runInShell: true,
        );
        return res.exitCode == 0;
      }
      if (Platform.isLinux) {
        final res = await Process.run('xdg-open', <String>[target]);
        return res.exitCode == 0;
      }
    } catch (_) {}

    return false;
  }
}
