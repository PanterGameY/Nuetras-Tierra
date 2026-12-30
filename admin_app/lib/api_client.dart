import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'platform_helper.dart';

class ApiClient {
  static const String defaultUrl = kIsWeb
      ? '/_nt_panel_7c3e9a2b'
      : 'https://panterstudio.lat/_nt_ctrl_9f4a8c2e1b7d';
  static const String _appKey = 'nt_ps_8f3d9a1c7e2b604f5a9d3c8e1b4a7f20';

  String baseUrl = defaultUrl;
  String? _cookie;
  final http.Client _client = http.Client();

  void setBaseUrl(String url) {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isNotEmpty) baseUrl = cleaned;
  }

  Future<Map<String, dynamic>?> restoreSession() async {
    try {
      if (!kIsWeb) {
        final saved = await loadSavedSession();
        if (saved == null) return null;
        final savedUrl = saved['baseUrl'] ?? '';
        final savedCookie = saved['cookie'] ?? '';
        if (savedUrl.isNotEmpty) baseUrl = savedUrl;
        if (savedCookie.isEmpty) return null;
        _cookie = savedCookie;
      }
      final res = await getBootstrap();
      return res['user'] as Map<String, dynamic>?;
    } catch (_) {
      _cookie = null;
      return null;
    }
  }

  Future<void> saveSession(bool remember) async {
    if (kIsWeb) return;
    if (remember) {
      await saveSessionData(baseUrl, _cookie);
    } else {
      await clearSessionData();
    }
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final req = http.Request(method, uri);
    req.headers['Content-Type'] = 'application/json; charset=utf-8';
    req.headers['X-NT-App-Key'] = _appKey;
    if (!kIsWeb && _cookie != null && _cookie!.isNotEmpty) {
      req.headers['Cookie'] = _cookie!;
    }
    if (body != null) {
      req.body = jsonEncode(body);
    }

    final streamed = await _client.send(req).timeout(const Duration(seconds: 12));
    final res = await http.Response.fromStream(streamed);

    if (!kIsWeb) {
      final setCookie = res.headers['set-cookie'];
      if (setCookie != null) {
        for (final part in setCookie.split(',')) {
          final pair = part.split(';').first.trim();
          if (pair.startsWith('nt_admin_session=')) {
            _cookie = pair;
          }
        }
      }
    }

    final raw = utf8.decode(res.bodyBytes);
    final data = raw.isNotEmpty ? (jsonDecode(raw) as Map<String, dynamic>) : <String, dynamic>{};
    if (res.statusCode >= 400) {
      throw Exception(data['error'] ?? 'HTTP ${res.statusCode}');
    }
    return data;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    return request('POST', '/api/auth/login', body: {'email': email, 'password': password});
  }

  Future<void> logout() async {
    try {
      await request('POST', '/api/auth/logout');
    } catch (_) {}
    _cookie = null;
    if (!kIsWeb) await clearSessionData();
  }

  Future<Map<String, dynamic>> initDiscordLogin() => request('POST', '/api/auth/discord/init');
  Future<Map<String, dynamic>> pollDiscordLogin(String state) =>
      request('GET', '/api/auth/discord/poll/${Uri.encodeComponent(state)}');

  Future<void> createStaff(String name, String email, String rankId, {String discord = '', String password = ''}) =>
      request('POST', '/api/staff', body: {
        'name': name,
        'email': email,
        'rank_id': rankId,
        'discord': discord,
        'password': password,
      });

  Future<void> deleteStaff(String id) => request('DELETE', '/api/staff/${Uri.encodeComponent(id)}');

  Future<void> updateRankPermissions(String rankId, List<String> permissions) =>
      request('PATCH', '/api/ranks/${Uri.encodeComponent(rankId)}', body: {'permissions': permissions});

  Future<Map<String, dynamic>> getBootstrap() => request('GET', '/api/bootstrap');
  Future<Map<String, dynamic>> getLive() => request('GET', '/api/live');
  Future<Map<String, dynamic>> getUnifiedTickets() => request('GET', '/api/tickets/unified');
  Future<Map<String, dynamic>> getDiscordMessages(String channelId) =>
      request('GET', '/api/discord/channel/${Uri.encodeComponent(channelId)}/messages');

  Future<void> replyUnifiedTicket(String uid, String message) =>
      request('POST', '/api/tickets/unified/reply', body: {'uid': uid, 'message': message});

  Future<void> claimUnifiedTicket(String uid) =>
      request('POST', '/api/tickets/unified/claim', body: {'uid': uid});

  Future<void> escalateUnifiedTicket(String uid, {String category = '', String assignedTo = '', String note = ''}) =>
      request('POST', '/api/tickets/unified/escalate', body: {
        'uid': uid,
        'category': category,
        'assigned_to': assignedTo,
        'note': note,
      });

  Future<void> closeUnifiedTicket(String uid) =>
      request('POST', '/api/tickets/unified/close', body: {'uid': uid});

  Future<void> deleteUnifiedTicket(String uid) =>
      request('DELETE', '/api/tickets/unified/${Uri.encodeComponent(uid)}');

  Future<void> setReportStatus(String threadId, String status) =>
      request('POST', '/api/reports/${Uri.encodeComponent(threadId)}/status', body: {'status': status});

  Future<void> publishDiscordPanel() => request('POST', '/api/discord/publish-panel');

  Future<Map<String, dynamic>> getWebOverview() => request('GET', '/api/web/overview');
  Future<Map<String, dynamic>> decideBetaTester(String id, String decision, {String discordId = ''}) =>
      request('POST', '/api/betatesters/${Uri.encodeComponent(id)}/decision', body: {
        'decision': decision,
        'discord_id': discordId,
      });
  Future<void> updatePlayer(String id, Map<String, dynamic> patch) =>
      request('PUT', '/api/web/player/${Uri.encodeComponent(id)}', body: patch);

  Future<void> sendAnnouncement(String title, String message, String priority) =>
      request('POST', '/api/announcements', body: {
        'title': title,
        'message': message,
        'priority': priority,
        'kind': 'aviso',
        'push_live': true,
      });

  Future<void> broadcastChat(String text) =>
      request('POST', '/api/chat/broadcast', body: {'text': text});

  Future<void> updateVisibility(bool maintenance, String message) =>
      request('PUT', '/api/web/config/siteVisibility', body: {
        'globalMaintenance': maintenance,
        'maintenanceMessage': message,
      });

  Future<void> addMedia(Map<String, dynamic> payload) =>
      request('POST', '/api/web/media', body: payload);

  Future<void> deleteMedia(String col, String id) =>
      request('DELETE', '/api/web/media/$col/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> getBans() => request('GET', '/api/moderation/bans');

  Future<void> sendModerationAction({
    required String playerId,
    required String playerName,
    required String type,
    required String message,
    double? durationHours,
  }) =>
      request('POST', '/api/moderation/action', body: {
        'player_id': playerId,
        'player_name': playerName,
        'type': type,
        'message': message,
        'duration_hours': durationHours,
      });

  Future<void> updateBan(String id, {double? durationHours, String? reason}) =>
      request('PATCH', '/api/moderation/bans/${Uri.encodeComponent(id)}', body: {
        if (durationHours != null || durationHours == null) 'duration_hours': durationHours,
        if (reason != null) 'reason': reason,
      });

  Future<void> unbanPlayer(String id) =>
      request('DELETE', '/api/moderation/bans/${Uri.encodeComponent(id)}');

  // --- LiveOps & Códigos Promo ---
  Future<Map<String, dynamic>> getCodes() => request('GET', '/api/codes');
  Future<Map<String, dynamic>> createCode({
    required String code,
    int monedas = 0,
    int esmeraldas = 0,
    int maxUses = 100,
  }) =>
      request('POST', '/api/codes', body: {
        'code': code,
        'monedas': monedas,
        'esmeraldas': esmeraldas,
        'max_usos': maxUses,
      });
  Future<void> deleteCode(String code) =>
      request('DELETE', '/api/codes/${Uri.encodeComponent(code)}');

  // --- VPS & Seguridad ---
  Future<Map<String, dynamic>> getVpsMetrics() => request('GET', '/api/vps/metrics');
  Future<Map<String, dynamic>> restartVpsService(String service) =>
      request('POST', '/api/vps/restart', body: {'service': service});
  Future<Map<String, dynamic>> getSessions() => request('GET', '/api/sessions');
  Future<void> revokeSession(String prefix) =>
      request('DELETE', '/api/sessions/${Uri.encodeComponent(prefix)}');

  // --- Notificaciones Globales (Web + Juego) ---
  Future<Map<String, dynamic>> getNotifications() => request('GET', '/api/notifications');
  Future<Map<String, dynamic>> createNotification({
    required String title,
    required String message,
    String imageUrl = '',
    String badge = 'ANUNCIO',
    bool playSound = true,
    bool showOnWeb = true,
    bool showOnGame = true,
  }) =>
      request('POST', '/api/notifications', body: {
        'title': title,
        'message': message,
        'image_url': imageUrl,
        'badge': badge,
        'play_sound': playSound,
        'show_on_web': showOnWeb,
        'show_on_game': showOnGame,
      });
  Future<void> toggleNotification(String id, bool active) =>
      request('PATCH', '/api/notifications/${Uri.encodeComponent(id)}', body: {'active': active});
  Future<void> deleteNotification(String id) =>
      request('DELETE', '/api/notifications/${Uri.encodeComponent(id)}');

  // --- Novedades & Actualizaciones con IA ---
  Future<Map<String, dynamic>> getUpdates() => request('GET', '/api/updates');
  Future<Map<String, dynamic>> generateUpdateAiDraft({
    required String notes,
    String version = 'v2.0',
    String category = 'Actualización',
  }) =>
      request('POST', '/api/updates/ai-draft', body: {
        'notes': notes,
        'version': version,
        'category': category,
      });
  Future<Map<String, dynamic>> createUpdate({
    required String title,
    required String summary,
    required String body,
    String version = 'v2.0',
    String category = 'Actualización',
    String imageUrl = '',
  }) =>
      request('POST', '/api/updates', body: {
        'title': title,
        'summary': summary,
        'body': body,
        'version': version,
        'category': category,
        'image_url': imageUrl,
      });
  Future<void> deleteUpdate(String id) =>
      request('DELETE', '/api/updates/${Uri.encodeComponent(id)}');

  // --- Web Push (VAPID) ---
  Future<Map<String, dynamic>> getPushVapidKey() => request('GET', '/api/push/vapid-public-key');
  Future<Map<String, dynamic>> subscribePush(Map<String, dynamic> subscription) =>
      request('POST', '/api/push/subscribe', body: {'subscription': subscription});
  Future<Map<String, dynamic>> testWebPush(String kind) =>
      request('POST', '/api/push/test', body: {'kind': kind});

  // --- Asistente IA Unificado ---
  Future<Map<String, dynamic>> aiAssist({
    required String mode,
    required String input,
    Map<String, dynamic>? context,
  }) =>
      request('POST', '/api/ai/assist', body: {
        'mode': mode,
        'input': input,
        if (context != null) 'context': context,
      });
}
