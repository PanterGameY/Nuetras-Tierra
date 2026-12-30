'use strict';

self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(self.clients.claim());
});

// Real background Web Push handler (works even when Chrome is closed!)
self.addEventListener('push', (event) => {
  let payload = {};
  try {
    if (event.data) {
      payload = event.data.json();
    }
  } catch (_) {
    try {
      payload = { title: 'Panel Admin PS', body: event.data.text() };
    } catch (_) {}
  }

  const title = payload.title || 'Panter Studio · Panel Admin';
  const options = {
    body: payload.body || 'Tienes una nueva alerta en el panel.',
    icon: payload.icon || 'icons/ps_notif_icon.png',
    badge: payload.badge || 'icons/ps_notif_badge.png',
    image: payload.image || 'icons/ps_notif_banner.png',
    tag: payload.tag || ('nt-push-' + Date.now()),
    renotify: true,
    vibrate: payload.vibrate || [160, 70, 160],
    actions: Array.isArray(payload.actions) ? payload.actions : [],
    data: payload.data || { url: '/_nt_panel_7c3e9a2b/' },
  };

  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const data = event.notification.data || {};
  const action = event.action || '';
  const targetTab = action === 'view_bans' ? 'bans' : (data.tab || 'tickets');
  const targetUid = data.uid || '';
  const baseUrl = '/_nt_panel_7c3e9a2b/';
  const qs = new URLSearchParams();
  if (targetTab) qs.set('tab', targetTab);
  if (targetUid) qs.set('uid', targetUid);
  const targetUrl = qs.toString() ? `${baseUrl}?${qs.toString()}` : baseUrl;

  event.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clients) => {
      for (const client of clients) {
        if ('focus' in client) {
          try {
            client.postMessage({
              type: 'NT_NOTIF_CLICK',
              tab: targetTab,
              uid: targetUid,
              action: action,
            });
          } catch (_) {}
          return client.focus();
        }
      }
      if (self.clients.openWindow) {
        return self.clients.openWindow(targetUrl);
      }
    })
  );
});
