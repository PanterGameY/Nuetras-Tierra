Future<void> openExternalUrl(String url) async {}
Future<Map<String, String>?> loadSavedSession() async => null;
Future<void> saveSessionData(String baseUrl, String? cookie) async {}
Future<void> clearSessionData() async {}
bool isWebNotifSupported() => false;
String getWebNotifPermission() => 'unsupported';
Future<bool> requestWebNotifPermission() async => false;
void showWebNotification(String title, String body, {String iconUrl = '', String imageUrl = ''}) {}
bool loadBoolPref(String key, bool fallback) => fallback;
void saveBoolPref(String key, bool value) {}
