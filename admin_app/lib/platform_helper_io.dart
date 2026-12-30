import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

File _sessionFile() {
  if (Platform.isWindows) {
    final dir = Platform.environment['LOCALAPPDATA'] ?? '.';
    return File('$dir\\nt_admin_session.json');
  }
  if (Platform.isMacOS) {
    final home = Platform.environment['HOME'] ?? '.';
    return File('$home/Library/Application Support/com.panterstudio.nt_admin_app/nt_admin_session.json');
  }
  if (Platform.isAndroid) {
    return File('/data/data/com.panterstudio.nt_admin_app/files/nt_admin_session.json');
  }
  return File('${Directory.systemTemp.path}/nt_admin_session.json');
}

Future<void> openExternalUrl(String url) async {
  if (Platform.isWindows) {
    await Process.run('powershell', ['-NoProfile', '-Command', 'Start-Process "$url"']);
  } else if (Platform.isMacOS) {
    await Process.run('open', [url]);
  } else if (Platform.isAndroid) {
    const ch = MethodChannel('com.panterstudio.nt_admin/browser');
    await ch.invokeMethod('openUrl', {'url': url});
  }
}

Future<Map<String, String>?> loadSavedSession() async {
  try {
    final f = _sessionFile();
    if (!await f.exists()) return null;
    final raw = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    return {
      'baseUrl': (raw['baseUrl'] ?? '').toString(),
      'cookie': (raw['cookie'] ?? '').toString(),
    };
  } catch (_) {
    return null;
  }
}

Future<void> saveSessionData(String baseUrl, String? cookie) async {
  try {
    final f = _sessionFile();
    if (cookie != null && cookie.isNotEmpty) {
      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode({'baseUrl': baseUrl, 'cookie': cookie}));
    } else if (await f.exists()) {
      await f.delete();
    }
  } catch (_) {}
}

Future<void> clearSessionData() async {
  try {
    final f = _sessionFile();
    if (await f.exists()) await f.delete();
  } catch (_) {}
}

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
