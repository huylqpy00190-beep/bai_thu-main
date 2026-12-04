import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class CustomerSessionStorage {
  static const String _lastOrderKey = 'customer_last_order_code';
  static const String _clientTokenKey = 'customer_client_token';
  static const String _ownedOrdersKey = 'customer_my_order_codes';

  static String _generateRandomToken() {
    Random rng;
    try {
      rng = Random.secure();
    } catch (_) {
      rng = Random();
    }
    const String chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final StringBuffer buf = StringBuffer(
      'ct_${DateTime.now().millisecondsSinceEpoch}_',
    );
    for (int i = 0; i < 24; i++) {
      buf.write(chars[rng.nextInt(chars.length)]);
    }
    return buf.toString();
  }

  static Future<String> getOrCreateClientToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String existing = prefs.getString(_clientTokenKey)?.trim() ?? '';
    if (existing.length >= 8) return existing;
    final String created = _generateRandomToken();
    await prefs.setString(_clientTokenKey, created);
    return created;
  }

  static Future<void> setClientToken(String token) async {
    final String clean = token.trim();
    if (clean.length < 8) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clientTokenKey, clean);
  }

  static Future<String> getLastOrderCode() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastOrderKey)?.trim() ?? '';
  }

  static Future<void> setLastOrderCode(String code) async {
    final String clean = code.trim();
    if (clean.isEmpty) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastOrderKey, clean);

    final List<String> current =
        List<String>.from(prefs.getStringList(_ownedOrdersKey) ?? <String>[]);
    current.removeWhere((String e) => e.toUpperCase() == clean.toUpperCase());
    current.insert(0, clean);
    if (current.length > 10) {
      current.removeRange(10, current.length);
    }
    await prefs.setStringList(_ownedOrdersKey, current);
  }

  static Future<void> clearLastOrderCode() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastOrderKey);
  }

  static Future<List<String>> getOwnedOrderCodes() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_ownedOrdersKey) ?? const <String>[];
  }
}
