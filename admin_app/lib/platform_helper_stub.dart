Future<void> openExternalUrl(String url) async {}
Future<Map<String, String>?> loadSavedSession() async => null;
Future<void> saveSessionData(String baseUrl, String? cookie) async {}
Future<void> clearSessionData() async {}
bool isWebNotifSupported() => false;
String getWebNotifPermission() => 'unsupported';
Future<bool> requestWebNotifPermission() async => false;
void showWebNotification(
  String title,
  String body, {
  String iconUrl = '',
  String imageUrl = '',
  String tag = '',
  List<Map<String, String>>? actions,
  Map<String, String>? data,
}) {}
void playNotifChime({bool urgent = false}) {}
Future<Map<String, dynamic>?> subscribeWebPush(String vapidPublicKey) async => null;
void listenNotifClicks(void Function(String tab, String uid) onClick) {}
bool loadBoolPref(String key, bool fallback) => fallback;
void saveBoolPref(String key, bool value) {}
