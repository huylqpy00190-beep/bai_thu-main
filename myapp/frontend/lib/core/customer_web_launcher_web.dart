import 'dart:js_interop';

@JS('window')
external _JSBrowserWindow get _window;

extension type _JSBrowserWindow._(JSObject _) implements JSObject {
  external _JSLocation get location;
}

extension type _JSLocation._(JSObject _) implements JSObject {
  external String get protocol;
  external String get hostname;
  external String get href;
  external set href(String value);
}

class CustomerWebLauncher {
  static const String _envCustomerUrl =
      String.fromEnvironment('CUSTOMER_WEB_URL');

  static String resolveCustomerUrl() {
    if (_envCustomerUrl.trim().isNotEmpty) {
      return _envCustomerUrl.trim();
    }
    try {
      final String protocol = _window.location.protocol.trim().isNotEmpty
          ? _window.location.protocol.trim()
          : 'http:';
      final String host = _window.location.hostname.trim().isNotEmpty
          ? _window.location.hostname.trim()
          : 'localhost';
      return '$protocol//$host:8084/';
    } catch (_) {
      return 'http://localhost:8084/';
    }
  }

  static Future<bool> openCustomerWebsite() async {
    final String target = resolveCustomerUrl();
    try {
      _window.location.href = target;
      return true;
    } catch (_) {
      return false;
    }
  }
}
