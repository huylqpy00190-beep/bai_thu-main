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
    final prefs = await SharedPreferences.getInstance();
    final currentRole = (prefs.getString('role') ?? '').trim().toUpperCase();
    if (currentRole == 'ADMIN') return true;
    final permissions = prefs.getStringList('permissions');
    if (permissions != null) {
      return permissions.contains('dashboard.read');
    }
    return currentRole == 'MANAGER';
  }

  static String _permissionPrefixForPath(String path) {
    final clean = path.trim();
    if (clean == '/store-settings') return 'settings';
    if (clean.startsWith('/')) return clean.substring(1);
    return clean;
  }

  static bool canAccessPathSync({
    required String path,
    required String role,
    required List<String>? permissions,
  }) {
    final r = role.trim().toUpperCase();
    if (r.isEmpty || r == 'ADMIN') return true;
    if (path == '/employees' || path == '/roles' || path == '/backup') {
      return false;
    }
    if (path == '/layout') return true;
    if (path == '/dashboard') {
      return permissions != null
          ? permissions.contains('dashboard.read')
          : r == 'MANAGER';
    }
    if (permissions == null) {
      return r == 'MANAGER';
    }
    final prefix = _permissionPrefixForPath(path);
    return permissions.contains('$prefix.read') ||
        permissions.contains('$prefix.write') ||
        permissions.contains('$prefix.checkout');
  }

  static Future<bool> canAccessPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    return canAccessPathSync(
      path: path,
      role: prefs.getString('role') ?? '',
      permissions: prefs.getStringList('permissions'),
    );
  }

  static bool canWriteEndpointSync({
    required String apiOrPath,
    required String role,
    required List<String>? permissions,
  }) {
    final r = role.trim().toUpperCase();
    if (r.isEmpty || r == 'ADMIN') return true;
    if (permissions == null) return r == 'MANAGER';
    final seg = apiOrPath.replaceAll('/', '').trim();
    return permissions.contains('$seg.write') ||
        permissions.contains('$seg.create') ||
        permissions.contains('$seg.update') ||
        permissions.contains('$seg.delete');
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
