import 'dart:js_interop';
import 'dart:math';

@JS('window')
external _JSWindow get _window;

extension type _JSWindow._(JSObject _) implements JSObject {
  external String get name;
  external set name(String value);
  external _JSStorage get sessionStorage;
  external _JSStorage get localStorage;
}

extension type _JSStorage._(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

class CustomerSessionStorage {
  static String? _cachedTabId;

  static String _randomToken(String prefix, int length) {
    Random rng;
    try {
      rng = Random.secure();
    } catch (_) {
      rng = Random();
    }
    const String chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final StringBuffer buf = StringBuffer(
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_',
    );
    for (int i = 0; i < length; i++) {
      buf.write(chars[rng.nextInt(chars.length)]);
    }
    return buf.toString();
  }

  /// Mỗi tab / cửa sổ trình duyệt có một `window.name` riêng biệt:
  /// - Tải lại trang (F5 / Cmd+R / Hot Restart) giữ nguyên `window.name` -> khách đó vẫn thấy đơn của mình.
  /// - Mở tab mới, cửa sổ mới hoặc nhân đôi tab đều có `window.name` rỗng -> tạo phiên mới hoàn toàn,
  ///   không bao giờ thấy mã đơn của khách ở cửa sổ khác.
  static String _ensureTabId() {
    if (_cachedTabId != null && _cachedTabId!.isNotEmpty) {
      return _cachedTabId!;
    }
    try {
      // Xóa khóa dùng chung cũ trong localStorage (nếu có từ phiên bản trước)
      _window.localStorage.removeItem('flutter.customer_last_order_code');
      _window.localStorage.removeItem('customer_last_order_code');
    } catch (_) {}

    try {
      final String currentName = _window.name.trim();
      if (currentName.startsWith('rpos_tab_') && currentName.length >= 16) {
        _cachedTabId = currentName;
        return currentName;
      }
      final String nextTabId = _randomToken('rpos_tab', 12);
      _window.name = nextTabId;
      _cachedTabId = nextTabId;
      return nextTabId;
    } catch (_) {
      _cachedTabId = _randomToken('rpos_tab', 12);
      return _cachedTabId!;
    }
  }

  static String get _tokenKey => 'rpos_ct_${_ensureTabId()}';
  static String get _lastOrderKey => 'rpos_last_order_${_ensureTabId()}';
  static String get _ownedOrdersKey => 'rpos_owned_orders_${_ensureTabId()}';

  static Future<String> getOrCreateClientToken() async {
    try {
      final String existing =
          (_window.sessionStorage.getItem(_tokenKey) ?? '').trim();
      if (existing.length >= 8) return existing;
      final String created = _randomToken('ct', 24);
      _window.sessionStorage.setItem(_tokenKey, created);
      return created;
    } catch (_) {
      return _randomToken('ct', 24);
    }
  }

  static Future<void> setClientToken(String token) async {
    final String clean = token.trim();
    if (clean.length < 8) return;
    try {
      _window.sessionStorage.setItem(_tokenKey, clean);
    } catch (_) {}
  }

  static Future<String> getLastOrderCode() async {
    try {
      return (_window.sessionStorage.getItem(_lastOrderKey) ?? '').trim();
    } catch (_) {
      return '';
    }
  }

  static Future<void> setLastOrderCode(String code) async {
    final String clean = code.trim();
    if (clean.isEmpty) return;
    try {
      _window.sessionStorage.setItem(_lastOrderKey, clean);
      final List<String> current = await getOwnedOrderCodes();
      final List<String> updated = <String>[
        clean,
        for (final String item in current)
          if (item.toUpperCase() != clean.toUpperCase()) item,
      ];
      if (updated.length > 10) {
        updated.removeRange(10, updated.length);
      }
      _window.sessionStorage.setItem(_ownedOrdersKey, updated.join(','));
    } catch (_) {}
  }

  static Future<void> clearLastOrderCode() async {
    try {
      _window.sessionStorage.removeItem(_lastOrderKey);
    } catch (_) {}
  }

  static Future<List<String>> getOwnedOrderCodes() async {
    try {
      final String raw =
          (_window.sessionStorage.getItem(_ownedOrdersKey) ?? '').trim();
      if (raw.isEmpty) return const <String>[];
      return raw
          .split(',')
          .map((String s) => s.trim())
          .where((String s) => s.isNotEmpty)
          .toList();
    } catch (_) {
      return const <String>[];
    }
  }
}
