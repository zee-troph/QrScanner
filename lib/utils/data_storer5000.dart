import 'package:shared_preferences/shared_preferences.dart';

class DataStorer5000 {
  static const _keyCredentials = 'credentials';
  static const _keyAutoLoginCount = 'auto_login_count';
  static const _keyDownloadedSessions = 'downloaded_sessions';

  Future<void> saveCredentials(String id, String password, String userType) async {
    final prefs = await SharedPreferences.getInstance();
    await setAutoLoginCount(0);
    await prefs.setStringList(_keyCredentials, [id, password, userType.toString()]);
  }

  Future<List<String>> getDownloadedSessions() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyDownloadedSessions) ?? [];
  }

  Future<void> addDownloadedSession(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getDownloadedSessions();
    if (!current.contains(sessionId)) {
      current.add(sessionId);
      await prefs.setStringList(_keyDownloadedSessions, current);
    }
  }

  Future<bool> isSessionDownloaded(String sessionId) async {
    final list = await getDownloadedSessions();
    return list.contains(sessionId);
  }

  Future<Map<String, String>?> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final creds = prefs.getStringList(_keyCredentials);
    if (creds == null || creds.length < 3) return null;
    return {'id': creds[0], 'password': creds[1], 'user_type': creds[2]};
  }

  Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCredentials);
  }

  Future<int> getAutoLoginCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyAutoLoginCount) ?? 0;
  }

  Future<void> incrementAutoLoginCount() async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getAutoLoginCount();
    await prefs.setInt(_keyAutoLoginCount, current + 1);
  }

  Future<void> setAutoLoginCount(int count) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyAutoLoginCount, count);
  }


}
