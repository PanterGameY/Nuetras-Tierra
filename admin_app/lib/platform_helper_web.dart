import 'dart:js_interop';
import 'dart:js_interop_unsafe';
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

bool isWebNotifSupported() => true;

String getWebNotifPermission() {
  try {
    return web.Notification.permission;
  } catch (_) {
    return 'unsupported';
  }
}

Future<bool> requestWebNotifPermission() async {
  try {
    final perm = await web.Notification.requestPermission().toDart;
    return perm.toDart == 'granted';
  } catch (_) {
    return false;
  }
}

web.ServiceWorkerRegistration? _notifSwReg;

Future<web.ServiceWorkerRegistration?> _asegurarNotifSw() async {
  if (_notifSwReg != null) return _notifSwReg;
  try {
    final sw = web.window.navigator.serviceWorker;
    final reg = await sw.register(
      'nt_notif_sw.js'.toJS,
      web.RegistrationOptions(scope: '/_nt_panel_7c3e9a2b/'),
    ).toDart;
    _notifSwReg = reg;
    return reg;
  } catch (_) {
    return null;
  }
}

void showWebNotification(String title, String body, {String iconUrl = '', String imageUrl = ''}) {
  try {
    if (web.Notification.permission != 'granted') return;
    final resolvedIcon = iconUrl.isNotEmpty ? iconUrl : 'icons/ps_notif_icon.png';
    final resolvedImage = imageUrl.isNotEmpty ? imageUrl : 'icons/ps_notif_banner.png';
    final opts = web.NotificationOptions(
      body: body,
      icon: resolvedIcon,
      badge: 'icons/ps_notif_badge.png',
      tag: 'panter-admin-alert',
      renotify: true,
    );
    // Attach rich banner image & vibration via JS interop (supported on Chrome Android/Desktop).
    final jsOpts = opts as JSObject;
    jsOpts.setProperty('image'.toJS, resolvedImage.toJS);
    jsOpts.setProperty('vibrate'.toJS, [160, 70, 160].jsify());
    _asegurarNotifSw().then((reg) {
      if (reg != null) {
        try {
          reg.showNotification(title, opts);
          return;
        } catch (_) {}
      }
      try {
        web.Notification(title, opts);
      } catch (_) {}
    }).catchError((_) {
      try {
        web.Notification(title, opts);
      } catch (_) {}
    });
  } catch (_) {
    try {
      final opts = web.NotificationOptions(
        body: body,
        icon: 'icons/ps_notif_icon.png',
        badge: 'icons/ps_notif_badge.png',
      );
      (opts as JSObject).setProperty('image'.toJS, 'icons/ps_notif_banner.png'.toJS);
      web.Notification(title, opts);
    } catch (_) {}
  }
}

bool loadBoolPref(String key, bool fallback) {
  try {
    final v = web.window.localStorage.getItem(key);
    if (v == null) return fallback;
    return v == '1';
  } catch (_) {
    return fallback;
  }
}

void saveBoolPref(String key, bool value) {
  try {
    web.window.localStorage.setItem(key, value ? '1' : '0');
  } catch (_) {}
}
