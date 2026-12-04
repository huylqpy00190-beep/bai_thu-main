import 'package:shared_preferences/shared_preferences.dart';

class AuthStore {
  static Future<void> save(Map data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', '${data['token'] ?? ''}');
    await prefs.setString('name', '${data['name'] ?? ''}');
    await prefs.setString('role', '${data['role'] ?? ''}');
    if (data['permissions'] is List) {
      await prefs.setStringList(
        'permissions',
        (data['permissions'] as List).map((e) => '$e').toList(),
      );
    } else {
      await prefs.remove('permissions');
    }
  }

  static Future<String?> token() async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<String?> name() async =>
      (await SharedPreferences.getInstance()).getString('name');

  static Future<String?> role() async =>
      (await SharedPreferences.getInstance()).getString('role');

  static Future<bool> isLoggedIn() async {
    final currentToken = (await token())?.trim() ?? '';
    return currentToken.isNotEmpty;
  }

  static Future<bool> hasRole(Iterable<String> roles) async {
    final currentRole = ((await role()) ?? '').trim().toUpperCase();
    return roles.map((e) => e.toUpperCase()).contains(currentRole);
  }

  static Future<bool> canViewDashboard() async {
    final currentRole = ((await role()) ?? '').trim().toUpperCase();
    if (currentRole == 'ADMIN' || currentRole == 'MANAGER') return true;
    final prefs = await SharedPreferences.getInstance();
    final permissions = prefs.getStringList('permissions');
    if (permissions != null) {
      return permissions.contains('dashboard.read');
    }
    return false;
  }

  static Future<String> landingRouteForStaff() async =>
      (await canViewDashboard()) ? '/dashboard' : '/layout';

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('name');
    await prefs.remove('role');
    await prefs.remove('permissions');
  }
}
