import 'package:web/web.dart' as web;

Future<void> openExternalUrl(String url) async {
  web.window.open(url, '_blank');
}

Future<Map<String, String>?> loadSavedSession() async {
  try {
    final cookie = web.window.localStorage.getItem('nt_web_session');
    if (cookie == null || cookie.isEmpty) return null;
    return {'baseUrl': '', 'cookie': cookie};
  } catch (_) {
    return null;
  }
}

Future<void> saveSessionData(String baseUrl, String? cookie) async {
  try {
    if (cookie != null && cookie.isNotEmpty) {
      web.window.localStorage.setItem('nt_web_session', cookie);
    } else {
      web.window.localStorage.removeItem('nt_web_session');
    }
  } catch (_) {}
}

Future<void> clearSessionData() async {
  try {
    web.window.localStorage.removeItem('nt_web_session');
  } catch (_) {}
}
