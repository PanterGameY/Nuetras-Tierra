import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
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
    final reg = await sw
        .register(
          'nt_notif_sw.js'.toJS,
          web.RegistrationOptions(scope: '/_nt_panel_7c3e9a2b/'),
        )
        .toDart;
    _notifSwReg = reg;
    return reg;
  } catch (_) {
    return null;
  }
}

void showWebNotification(
  String title,
  String body, {
  String iconUrl = '',
  String imageUrl = '',
  String tag = '',
  List<Map<String, String>>? actions,
  Map<String, String>? data,
}) {
  try {
    if (web.Notification.permission != 'granted') return;
    final resolvedIcon = iconUrl.isNotEmpty ? iconUrl : 'icons/ps_notif_icon.png';
    final resolvedImage = imageUrl.isNotEmpty ? imageUrl : 'icons/ps_notif_banner.png';
    final resolvedTag = tag.isNotEmpty
        ? tag
        : 'nt-alert-${DateTime.now().millisecondsSinceEpoch}';
    final opts = web.NotificationOptions(
      body: body,
      icon: resolvedIcon,
      badge: 'icons/ps_notif_badge.png',
      tag: resolvedTag,
      renotify: true,
    );
    final jsOpts = opts as JSObject;
    jsOpts.setProperty('image'.toJS, resolvedImage.toJS);
    jsOpts.setProperty('vibrate'.toJS, [160, 70, 160].jsify());
    if (data != null && data.isNotEmpty) {
      jsOpts.setProperty('data'.toJS, data.jsify());
    }
    if (actions != null && actions.isNotEmpty) {
      jsOpts.setProperty('actions'.toJS, actions.jsify());
    }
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

void playNotifChime({bool urgent = false}) {
  try {
    final ctx = web.AudioContext();
    final now = ctx.currentTime;
    final freqs = urgent ? [660.0, 880.0, 990.0] : [587.33, 880.0];
    for (var i = 0; i < freqs.length; i++) {
      final osc = ctx.createOscillator();
      final gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(freqs[i], now + i * 0.09);
      gain.gain.setValueAtTime(0.0001, now + i * 0.09);
      gain.gain.exponentialRampToValueAtTime(0.11, now + i * 0.09 + 0.02);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + i * 0.09 + 0.24);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now + i * 0.09);
      osc.stop(now + i * 0.09 + 0.26);
    }
  } catch (_) {}
}

Uint8List _urlBase64ToUint8List(String base64String) {
  final padding = '=' * ((4 - base64String.length % 4) % 4);
  final b64 = (base64String + padding).replaceAll('-', '+').replaceAll('_', '/');
  return Uint8List.fromList(base64Decode(b64));
}

Future<Map<String, dynamic>?> subscribeWebPush(String vapidPublicKey) async {
  if (vapidPublicKey.isEmpty) return null;
  try {
    if (web.Notification.permission != 'granted') return null;
    final reg = await _asegurarNotifSw();
    if (reg == null) return null;
    final pushMgr = reg.pushManager;
    var sub = await pushMgr.getSubscription().toDart;
    if (sub == null) {
      final keyBytes = _urlBase64ToUint8List(vapidPublicKey);
      final opts = web.PushSubscriptionOptionsInit(
        userVisibleOnly: true,
        applicationServerKey: keyBytes.toJS,
      );
      sub = await pushMgr.subscribe(opts).toDart;
    }
    final jsSub = sub.toJSON();
    final jsonStr = (web.window as JSObject)
        .getProperty<JSObject>('JSON'.toJS)
        .callMethod<JSString>('stringify'.toJS, jsSub)
        .toDart;
    final decoded = jsonDecode(jsonStr);
    if (decoded is Map<String, dynamic>) return decoded;
    return null;
  } catch (_) {
    return null;
  }
}

bool _notifListenerAttached = false;

void listenNotifClicks(void Function(String tab, String uid) onClick) {
  try {
    // Check initial URL query params (when opened from a closed tab)
    final uri = Uri.tryParse(web.window.location.href);
    if (uri != null) {
      final qTab = uri.queryParameters['tab'] ?? '';
      final qUid = uri.queryParameters['uid'] ?? '';
      if (qTab.isNotEmpty || qUid.isNotEmpty) {
        onClick(qTab, qUid);
        // Clean query params so refresh doesn't re-trigger
        final clean = uri.replace(queryParameters: {}).toString();
        web.window.history.replaceState(null, '', clean);
      }
    }
    if (_notifListenerAttached) return;
    _notifListenerAttached = true;
    final sw = web.window.navigator.serviceWorker;
    sw.addEventListener(
      'message',
      (web.MessageEvent ev) {
        try {
          final raw = ev.data;
          if (raw == null) return;
          final obj = raw as JSObject;
          final type = obj.getProperty<JSString?>('type'.toJS)?.toDart ?? '';
          if (type == 'NT_NOTIF_CLICK') {
            final tab = obj.getProperty<JSString?>('tab'.toJS)?.toDart ?? '';
            final uid = obj.getProperty<JSString?>('uid'.toJS)?.toDart ?? '';
            onClick(tab, uid);
          }
        } catch (_) {}
      }.toJS,
    );
  } catch (_) {}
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
