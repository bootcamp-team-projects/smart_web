import 'session_storage.dart';

class MockAuthSession {
  MockAuthSession._();

  static const _accessTokenKey = 'harvest_slot_access_token';
  static const _roleKey = 'harvest_slot_role';

  static bool isLoggedIn = false;
  static String? accessToken;
  static String? role;

  static Future<void> restore() async {
    final token = sessionStorage[_accessTokenKey];
    final userRole = sessionStorage[_roleKey];
    if (token == null || token.isEmpty) {
      logout();
      return;
    }

    isLoggedIn = true;
    accessToken = token;
    role = userRole;
  }

  static void login({String? token, String? userRole}) {
    isLoggedIn = true;
    accessToken = token;
    role = userRole;
    if (token != null && token.isNotEmpty) {
      sessionStorage[_accessTokenKey] = token;
    }
    if (userRole != null && userRole.isNotEmpty) {
      sessionStorage[_roleKey] = userRole;
    }
  }

  static void logout() {
    isLoggedIn = false;
    accessToken = null;
    role = null;
    sessionStorage.remove(_accessTokenKey);
    sessionStorage.remove(_roleKey);
  }
}
