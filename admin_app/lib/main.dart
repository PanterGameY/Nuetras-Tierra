import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_client.dart';
import 'platform_helper.dart';
import 'ui_theme.dart';
import 'studio_tabs.dart';

void main() {
  runApp(const NtAdminApp());
}

const _bgDark = Color(0xFF0E1014);
const _cardDark = Color(0xFF161920);
const _panelDark = Color(0xFF111318);
const _amber = Color(0xFFE0AD47);
const _crimson = Color(0xFFC74742);
const _green = Color(0xFF24E07A);
const _blue = Color(0xFF38BDF8);
const _frostBorder = Color(0x38C7CFD9);

class _GlassButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;
  final bool outlined;
  const _GlassButton({
    required this.child,
    required this.onPressed,
    this.color = _amber,
    this.textColor = Colors.black,
    this.outlined = false,
  });

  @override
  State<_GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<_GlassButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.onPressed != null;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover && active ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: widget.outlined
                ? LinearGradient(colors: [widget.color.withAlpha(_hover ? 45 : 22), widget.color.withAlpha(10)])
                : LinearGradient(colors: [widget.color, Color.lerp(widget.color, Colors.white, _hover ? 0.18 : 0.05)!]),
            border: Border.all(color: widget.color.withAlpha(widget.outlined ? 180 : 255), width: 1),
            boxShadow: _hover && active
                ? [BoxShadow(color: widget.color.withAlpha(75), blurRadius: 14, offset: const Offset(0, 3))]
                : [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: widget.onPressed,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: DefaultTextStyle(
                  style: TextStyle(
                    color: widget.outlined ? widget.color : widget.textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: widget.outlined ? widget.color : widget.textColor, size: 17),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NtAdminApp extends StatefulWidget {
  const NtAdminApp({super.key});
  @override
  State<NtAdminApp> createState() => _NtAdminAppState();
}

class _NtAdminAppState extends State<NtAdminApp> {
  final ApiClient api = ApiClient();
  Map<String, dynamic>? currentUser;
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final user = await api.restoreSession();
    if (mounted) {
      setState(() {
        currentUser = user;
        _checkingSession = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nuestra Tierra Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: _bgDark,
        colorScheme: const ColorScheme.dark(
          primary: _amber,
          secondary: _amber,
          error: _crimson,
          surface: _cardDark,
        ),
        cardTheme: CardThemeData(
          color: _cardDark,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _frostBorder, width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _panelDark,
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _frostBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _frostBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _amber, width: 1.5),
          ),
        ),
      ),
      home: _checkingSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : currentUser == null
              ? LoginScreen(api: api, onLoggedIn: (u) => setState(() => currentUser = u))
              : AdminHomeScreen(
                  api: api,
                  user: currentUser!,
                  onLogout: () async {
                    await api.logout();
                    if (mounted) setState(() => currentUser = null);
                  },
                ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final ApiClient api;
  final void Function(Map<String, dynamic> user) onLoggedIn;
  const LoginScreen({super.key, required this.api, required this.onLoggedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _urlCtrl = TextEditingController(text: ApiClient.defaultUrl);
  final _emailCtrl = TextEditingController(text: 'pantergamey@gmail.com');
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _remember = true;
  bool _showAdvanced = false;
  String? _error;
  Timer? _pollTimer;

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      widget.api.setBaseUrl(_urlCtrl.text);
      final res = await widget.api.login(_emailCtrl.text.trim(), _passCtrl.text);
      await widget.api.saveSession(_remember);
      widget.onLoggedIn((res['user'] as Map<String, dynamic>?) ?? {'name': _emailCtrl.text.trim()});
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithDiscord() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      widget.api.setBaseUrl(_urlCtrl.text);
      final init = await widget.api.initDiscordLogin();
      final state = init['state'].toString();
      final urlStr = init['authorize_url'].toString();
      await openExternalUrl(urlStr);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Completa el acceso en tu navegador...'),
            action: SnackBarAction(
              label: 'Copiar enlace',
              onPressed: () => Clipboard.setData(ClipboardData(text: urlStr)),
            ),
          ),
        );
      }

      _pollTimer?.cancel();
      int attempts = 0;
      int transientErrors = 0;
      _pollTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) async {
        attempts++;
        if (attempts > 80) {
          timer.cancel();
          if (mounted) setState(() { _loading = false; _error = 'Tiempo de espera agotado con Discord.'; });
          return;
        }
        try {
          final poll = await widget.api.pollDiscordLogin(state);
          transientErrors = 0;
          if (poll['pending'] == false && poll['user'] != null) {
            timer.cancel();
            await widget.api.saveSession(_remember);
            if (mounted) {
              ScaffoldMessenger.of(context).clearSnackBars();
              widget.onLoggedIn(poll['user'] as Map<String, dynamic>);
            }
          }
        } catch (e) {
          final msg = e.toString().replaceFirst('Exception: ', '');
          // Android puede pausar brevemente la red al pasar al navegador para autorizar Discord
          final esTransitorio = msg.contains('TimeoutException') || msg.contains('SocketException') || msg.contains('ClientException');
          if (esTransitorio && transientErrors < 5) {
            transientErrors++;
            return;
          }
          timer.cancel();
          if (mounted) setState(() { _loading = false; _error = msg; });
        }
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientCockpitBg(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: GlassCard(
                glow: true,
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [kAmber, Color(0xFFF3C969)]),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [BoxShadow(color: kAmber.withAlpha(90), blurRadius: 16)],
                          ),
                          child: const Text('NT', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 19)),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('NUESTRA TIERRA 2.0', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: kAmber, letterSpacing: 0.6)),
                              Text('Centro de Soporte y Administración', style: TextStyle(fontSize: 12, color: Colors.white60)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Correo de Staff', prefixIcon: Icon(Icons.email_outlined)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Contraseña', prefixIcon: Icon(Icons.lock_outline)),
                      onSubmitted: (_) => _submit(),
                    ),
                    if (_showAdvanced) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _urlCtrl,
                        decoration: const InputDecoration(labelText: 'Servidor (Avanzado)'),
                      ),
                    ],
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setState(() => _showAdvanced = !_showAdvanced),
                        child: Text(_showAdvanced ? 'Ocultar servidor' : 'Configurar servidor', style: const TextStyle(fontSize: 12, color: Colors.white54)),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v ?? true),
                      title: const Text('Recordar mi sesión', style: TextStyle(fontSize: 13)),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                    if (_error != null) ...[
                      Text(_error!, style: const TextStyle(color: kCrimson, fontSize: 13)),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 4),
                    GlassButton(
                      onPressed: _loading ? null : _submit,
                      child: Center(
                        child: _loading
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                            : const Text('Entrar con Correo', style: TextStyle(fontSize: 15)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    GlassButton(
                      color: const Color(0xFF5865F2),
                      textColor: Colors.white,
                      onPressed: _loading ? null : _loginWithDiscord,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.discord, size: 20),
                          SizedBox(width: 8),
                          Text('Iniciar sesión con Discord', style: TextStyle(fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminHomeScreen extends StatefulWidget {
  final ApiClient api;
  final Map<String, dynamic> user;
  final VoidCallback onLogout;
  const AdminHomeScreen({super.key, required this.api, required this.user, required this.onLogout});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 820;
    final perms = ((widget.user['permissions'] as List?) ?? []).map((e) => e.toString()).toSet();
    final isFounder = widget.user['is_owner'] == true || widget.user['rank_id'] == 'fundador';

    final allTabs = <(String, IconData, String, Widget)>[
      ('tickets', Icons.confirmation_number_outlined, 'Tickets & Reportes', TicketsTab(api: widget.api)),
      ('jugadores', Icons.account_balance_wallet_outlined, 'Jugadores & Fondos', PlayersTab(api: widget.api)),
      ('jugadores', Icons.verified_user_outlined, 'Beta Testers', BetaTestersTab(api: widget.api)),
      ('comunidad', Icons.campaign_outlined, 'Servidor & Anuncios', ServerTab(api: widget.api)),
      ('comunidad', Icons.gavel_outlined, 'Baneos', BansTab(api: widget.api)),
      ('liveops', Icons.card_giftcard_outlined, 'LiveOps & Eventos', LiveOpsTab(api: widget.api)),
      ('liveops', Icons.notifications_active_outlined, 'Notificaciones', NotificationsTab(api: widget.api)),
      ('liveops', Icons.auto_awesome_outlined, 'Novedades & IA', UpdatesAiTab(api: widget.api)),
      ('infra', Icons.dns_outlined, 'VPS & Seguridad', InfraTab(api: widget.api)),
      ('webadmin', Icons.public_outlined, 'Web & Galería', WebMediaTab(api: widget.api)),
      ('staff', Icons.admin_panel_settings_outlined, 'Staff & Roles', StaffTab(api: widget.api)),
    ];

    final visibleTabs = allTabs.where((t) => isFounder || perms.contains(t.$1)).toList();
    if (visibleTabs.isEmpty) visibleTabs.add(allTabs.first);
    final safeIdx = _tab.clamp(0, visibleTabs.length - 1);

    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              backgroundColor: const Color(0xEB0E1219),
              elevation: 0,
              iconTheme: const IconThemeData(color: kAmber),
              title: Row(
                children: [
                  Icon(visibleTabs[safeIdx].$2, color: kAmber, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      visibleTabs[safeIdx].$3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Cerrar sesión',
                  icon: const Icon(Icons.logout, color: kCrimson),
                  onPressed: widget.onLogout,
                ),
              ],
            ),
      drawer: wide
          ? null
          : Drawer(
              backgroundColor: const Color(0xF50B0E14),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [kAmber, Color(0xFFF3C969)]),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('NT', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 16)),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('NUESTRA TIERRA', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.white)),
                                Text('PANEL ADMIN 2.0', style: TextStyle(fontSize: 10, color: kAmber, fontWeight: FontWeight.w700, letterSpacing: 1)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: kFrostBorder),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(10),
                        itemCount: visibleTabs.length,
                        itemBuilder: (ctx, i) {
                          final item = visibleTabs[i];
                          final active = i == safeIdx;
                          return ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            selected: active,
                            selectedTileColor: kAmber.withAlpha(32),
                            leading: Icon(item.$2, size: 20, color: active ? kAmber : Colors.white60),
                            title: Text(
                              item.$3,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? Colors.white : Colors.white70,
                              ),
                            ),
                            onTap: () {
                              setState(() => _tab = i);
                              Navigator.of(ctx).pop();
                            },
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${widget.user['name'] ?? 'Staff'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  Text('${widget.user['rank']?['name'] ?? widget.user['rank_id'] ?? 'Staff'}', style: const TextStyle(fontSize: 11, color: kAmber)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.logout, color: kCrimson),
                              onPressed: widget.onLogout,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: AmbientCockpitBg(
        child: Row(
          children: [
            if (wide)
              Container(
                width: 248,
                decoration: const BoxDecoration(
                  color: Color(0xEB0E1219),
                  border: Border(right: BorderSide(color: kFrostBorder)),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [kAmber, Color(0xFFF3C969)]),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [BoxShadow(color: kAmber.withAlpha(70), blurRadius: 12)],
                            ),
                            child: const Text('NT', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 16)),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('NUESTRA TIERRA', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: Colors.white)),
                                Text('PANEL ADMIN 2.0', style: TextStyle(fontSize: 10, color: kAmber, fontWeight: FontWeight.w700, letterSpacing: 1)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: kFrostBorder),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: visibleTabs.length,
                        itemBuilder: (_, i) {
                          final item = visibleTabs[i];
                          final active = i == safeIdx;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(() => _tab = i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: active ? kAmber.withAlpha(32) : Colors.transparent,
                                    border: Border.all(color: active ? kAmber.withAlpha(140) : Colors.transparent),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(item.$2, size: 19, color: active ? kAmber : Colors.white60),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(
                                          item.$3,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                            color: active ? Colors.white : Colors.white70,
                                          ),
                                        ),
                                      ),
                                      if (active)
                                        Container(width: 6, height: 6, decoration: const BoxDecoration(color: kAmber, shape: BoxShape.circle)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: GlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(width: 8, height: 8, decoration: const BoxDecoration(color: kGreen, shape: BoxShape.circle)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${widget.user['name'] ?? 'Staff'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.user['rank']?['name'] ?? widget.user['rank_id'] ?? 'Staff'}',
                              style: const TextStyle(fontSize: 11, color: kAmber),
                            ),
                            const SizedBox(height: 10),
                            GlassButton(
                              color: kCrimson,
                              outlined: true,
                              onPressed: widget.onLogout,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [Icon(Icons.logout, size: 15), SizedBox(width: 6), Text('Cerrar Sesión', style: TextStyle(fontSize: 12))],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Column(
                children: [
                  if (wide)
                    Container(
                      height: 58,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: const BoxDecoration(
                        color: Color(0xCC0D1016),
                        border: Border(bottom: BorderSide(color: kFrostBorder)),
                      ),
                      child: Row(
                        children: [
                          Icon(visibleTabs[safeIdx].$2, color: kAmber, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            visibleTabs[safeIdx].$3.toUpperCase(),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.8),
                          ),
                          const Spacer(),
                          const StatusPill(label: 'VPS Conectado', color: kGreen, icon: Icons.shield_outlined),
                        ],
                      ),
                    ),
                  if (!wide)
                    Container(
                      height: 48,
                      decoration: const BoxDecoration(
                        color: Color(0xCC0D1016),
                        border: Border(bottom: BorderSide(color: kFrostBorder)),
                      ),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        itemCount: visibleTabs.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final item = visibleTabs[i];
                          final active = i == safeIdx;
                          return InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => setState(() => _tab = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: active ? kAmber.withAlpha(38) : const Color(0xFF151922),
                                border: Border.all(color: active ? kAmber : kFrostBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(item.$2, size: 15, color: active ? kAmber : Colors.white60),
                                  const SizedBox(width: 6),
                                  Text(
                                    item.$3,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: active ? FontWeight.bold : FontWeight.w500,
                                      color: active ? kAmber : Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: KeyedSubtree(key: ValueKey(safeIdx), child: visibleTabs[safeIdx].$4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TicketsTab extends StatefulWidget {
  final ApiClient api;
  const TicketsTab({super.key, required this.api});

  @override
  State<TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends State<TicketsTab> {
  List<Map<String, dynamic>> _tickets = [];
  Map<String, dynamic>? _selected;
  List<dynamic> _selectedMsgs = [];
  String _filter = 'todos';
  bool _loading = true;
  bool _loadingChat = false;
  final _replyCtrl = TextEditingController();
  String _replyDraft = '';

  static const _quickReplies = [
    ('👋 Saludo', '¡Hola! Gracias por comunicarte con Nuestra Tierra. En un momento revisamos tu caso.'),
    ('🔍 Revisando', 'Estamos revisando tu caso en el sistema. Por favor espera unos minutos mientras lo verificamos.'),
    ('📸 Captura', '¿Podrías enviarnos una captura de pantalla o video donde se vea el problema para ayudarte más rápido?'),
    ('💰 Fondos', 'Los fondos ya fueron acreditados correctamente en tu cuenta. Reinicia o sincroniza tu perfil para verlos.'),
    ('🛠️ Bug', 'Hemos registrado este error para que el equipo técnico lo corrija en la próxima actualización. ¡Gracias por reportarlo!'),
    ('👤 Datos', 'Indícanos tu nombre de usuario en el juego y el correo con el que iniciaste sesión para poder revisarlo.'),
    ('✅ Resuelto', 'Tu solicitud ha sido resuelta. Si no necesitas nada más, puedes cerrar este ticket. ¡Buen viaje!'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getUnifiedTickets();
      _tickets = ((res['tickets'] as List?) ?? []).cast<Map<String, dynamic>>();
      if (_selected != null) {
        final match = _tickets.where((t) => t['uid'] == _selected!['uid']).toList();
        if (match.isNotEmpty) {
          await _selectTicket(match.first, popOnMobile: false);
        } else {
          _selected = null;
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectTicket(Map<String, dynamic> t, {bool popOnMobile = true}) async {
    setState(() {
      _selected = t;
      _loadingChat = t['messages'] == null && t['channel_id'] != null;
      _selectedMsgs = (t['messages'] as List?) ?? [];
    });
    if (t['messages'] == null && t['channel_id'] != null) {
      try {
        final r = await widget.api.getDiscordMessages(t['channel_id'].toString());
        if (mounted) {
          setState(() {
            _selectedMsgs = (r['messages'] as List?) ?? [];
            _loadingChat = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _loadingChat = false);
      }
    }
    if (popOnMobile && mounted && MediaQuery.of(context).size.width < 820) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              backgroundColor: _cardDark,
              title: Text('${t['subject'] ?? t['id']}', style: const TextStyle(fontSize: 15)),
            ),
            body: _buildDetailPanel(isMobilePage: true),
          ),
        ),
      );
    }
  }

  (String, Color) _statusStyle(String status) {
    switch (status) {
      case 'en_proceso':
        return ('En Proceso', _blue);
      case 'en_espera':
        return ('En Espera', _amber);
      case 'reparado':
        return ('Reparado (24h)', _green);
      case 'finalizado':
        return ('Finalizado (24h)', _green);
      case 'cerrado':
        return ('Cerrado', _crimson);
      default:
        return ('Abierto', _amber);
    }
  }

  Color _sourceColor(String src) {
    switch (src) {
      case 'juego':
        return _blue;
      case 'discord':
        return const Color(0xFF7289DA);
      case 'reportes':
        return _amber;
      case 'web':
        return _green;
      default:
        return _amber;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;
    final filtered = _tickets.where((t) => _filter == 'todos' || t['source'] == _filter).toList();

    final listPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          decoration: const BoxDecoration(
            color: _cardDark,
            border: Border(bottom: BorderSide(color: _frostBorder)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Bandeja de Tickets', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _amber)),
                  ),
                  IconButton(tooltip: 'Actualizar', onPressed: _load, icon: const Icon(Icons.refresh)),
                  const SizedBox(width: 4),
                  _GlassButton(
                    onPressed: () async {
                      try {
                        await widget.api.publishDiscordPanel();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Panel interactivo publicado en #tickets de Discord')),
                          );
                        }
                      } catch (e) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                      }
                    },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [Icon(Icons.campaign), SizedBox(width: 6), Text('Panel Discord')],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in const [
                    ('todos', 'Todos'),
                    ('juego', '🎮 Juego'),
                    ('discord', '💬 Discord'),
                    ('reportes', '⭕ Reportes'),
                    ('web', '🌐 Web'),
                  ])
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: _filter == item.$1,
                      selectedColor: _amber,
                      backgroundColor: _panelDark,
                      side: BorderSide(color: _filter == item.$1 ? _amber : _frostBorder),
                      labelStyle: TextStyle(color: _filter == item.$1 ? Colors.black : Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                      onSelected: (_) => setState(() => _filter = item.$1),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? const Center(child: Text('No hay tickets o reportes pendientes.', style: TextStyle(color: Colors.white60)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, i) {
                        final t = filtered[i];
                        final selected = _selected?['uid'] == t['uid'];
                        final st = _statusStyle((t['status'] ?? 'abierto').toString());
                        final srcColor = _sourceColor((t['source'] ?? '').toString());
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: LinearGradient(
                              colors: selected
                                  ? [const Color(0xFF212632), const Color(0xFF171B24)]
                                  : [const Color(0xFF181C24), const Color(0xFF13161D)],
                            ),
                            border: Border.all(color: selected ? _amber : _frostBorder, width: selected ? 1.5 : 1),
                            boxShadow: selected
                                ? [BoxShadow(color: _amber.withAlpha(45), blurRadius: 12, offset: const Offset(0, 3))]
                                : [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 6, offset: const Offset(0, 2))],
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _selectTicket(t),
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  Container(
                                    width: 4,
                                    decoration: BoxDecoration(
                                      color: srcColor,
                                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                                    ),
                                  ),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('${t['subject'] ?? t['id']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                                const SizedBox(height: 5),
                                                Text(
                                                  '${t['player_name']} • ${t['sourceLabel']}${(t['assigned_to'] != null && t['assigned_to'].toString().isNotEmpty) ? ' • 👤 ${t['assigned_to']}' : ''}',
                                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: st.$2.withAlpha(32),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: st.$2.withAlpha(150)),
                                            ),
                                            child: Text(st.$1, style: TextStyle(color: st.$2, fontSize: 11, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );

    if (!wide) return listPanel;

    return Row(
      children: [
        Expanded(flex: 5, child: listPanel),
        const VerticalDivider(width: 1, color: _frostBorder),
        Expanded(
          flex: 7,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _selected == null
                ? const Center(child: Text('Selecciona un ticket o reporte para atenderlo.', style: TextStyle(color: Colors.white54)))
                : KeyedSubtree(key: ValueKey(_selected!['uid']), child: _buildDetailPanel()),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailPanel({bool isMobilePage = false}) {
    final t = _selected!;
    final isReport = t['source'] == 'reportes';
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          color: _cardDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${t['subject'] ?? t['id']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _amber)),
                        Text(
                          '${t['player_name']} • ${t['category']} (${t['sourceLabel']})${(t['assigned_to'] != null && t['assigned_to'].toString().isNotEmpty) ? ' • Atiende: ${t['assigned_to']}' : ''}',
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _GlassButton(
                    color: _blue,
                    onPressed: () async {
                      await widget.api.claimUnifiedTicket(t['uid'].toString());
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket tomado')));
                      _load();
                    },
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.pan_tool_alt_outlined), SizedBox(width: 6), Text('Tomar Ticket')]),
                  ),
                  _GlassButton(
                    color: _amber,
                    outlined: true,
                    onPressed: () => _openEscalateDialog(t),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.trending_up), SizedBox(width: 6), Text('Elevar / Transferir')]),
                  ),
                  _GlassButton(
                    color: Colors.white70,
                    outlined: true,
                    onPressed: () async {
                      await widget.api.closeUnifiedTicket(t['uid'].toString());
                      if (isMobilePage && mounted) Navigator.pop(context);
                      _load();
                    },
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_outline), SizedBox(width: 6), Text('Cerrar')]),
                  ),
                  _GlassButton(
                    color: _crimson,
                    outlined: true,
                    onPressed: () async {
                      await widget.api.deleteUnifiedTicket(t['uid'].toString());
                      _selected = null;
                      if (isMobilePage && mounted) Navigator.pop(context);
                      _load();
                    },
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.delete_outline), SizedBox(width: 6), Text('Eliminar')]),
                  ),
                ],
              ),
              if (isReport) ...[
                const SizedBox(height: 10),
                const Text('Estado del Reporte (Reparado / Finalizado se eliminan tras 24h):', style: TextStyle(fontSize: 12, color: Colors.white70)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final st in const [
                      ('en_espera', '🟡 En Espera', _amber),
                      ('en_proceso', '🔵 En Proceso', _blue),
                      ('reparado', '🟢 Reparado (24h)', _green),
                      ('finalizado', '✅ Finalizado (24h)', _green),
                    ])
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: t['status'] == st.$1 ? st.$3 : _panelDark,
                          foregroundColor: t['status'] == st.$1 ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        onPressed: () async {
                          await widget.api.setReportStatus(t['id'].toString(), st.$1);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Estado actualizado a ${st.$2}')));
                          }
                          _load();
                        },
                        child: Text(st.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1, color: _frostBorder),
        Expanded(
          child: _loadingChat
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _selectedMsgs.length,
                  itemBuilder: (_, idx) {
                    final m = _selectedMsgs[idx] as Map<String, dynamic>;
                    final author = m['author'] is Map
                        ? (m['author']['global_name'] ?? m['author']['username'] ?? 'Usuario')
                        : (m['author'] ?? 'Usuario');
                    final text = m['text'] ?? m['content'] ?? '[Mensaje]';
                    final isStaff = m['role'] == 'staff' || (m['author'] is Map && m['author']['bot'] == true);
                    return Align(
                      alignment: isStaff ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        constraints: const BoxConstraints(maxWidth: 520),
                        decoration: BoxDecoration(
                          color: isStaff ? _amber.withAlpha(28) : _cardDark,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isStaff ? _amber.withAlpha(120) : _frostBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$author', style: TextStyle(color: isStaff ? _amber : _blue, fontSize: 11, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('$text', style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          color: _cardDark,
          child: t['status'] == 'cerrado'
              ? const Center(child: Text('Este ticket está cerrado.', style: TextStyle(color: Colors.white54)))
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 6, bottom: 8),
                            child: ActionChip(
                              avatar: const Icon(Icons.auto_awesome, size: 15, color: Color(0xFF00D2FF)),
                              label: const Text('Sugerir IA', style: TextStyle(fontSize: 11, color: Color(0xFF00D2FF), fontWeight: FontWeight.bold)),
                              onPressed: () async {
                                final t = _selected!;
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Generando sugerencia con IA...')));
                                try {
                                  final res = await widget.api.aiAssist(
                                    mode: 'ticket_reply',
                                    input: _replyCtrl.text.trim(),
                                    context: {
                                      'subject': t['subject'] ?? '',
                                      'category': t['category'] ?? '',
                                      'player': t['player_name'] ?? '',
                                      'messages': _selectedMsgs,
                                    },
                                  );
                                  final txt = (res['text'] ?? '').toString();
                                  if (txt.isNotEmpty && mounted) {
                                    _replyCtrl.text = txt;
                                    _replyCtrl.selection = TextSelection.fromPosition(TextPosition(offset: txt.length));
                                    setState(() => _replyDraft = txt);
                                  }
                                } catch (e) {
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error IA: $e')));
                                }
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 6, bottom: 8),
                            child: ActionChip(
                              avatar: const Icon(Icons.summarize_outlined, size: 15, color: Color(0xFFE0AD47)),
                              label: const Text('Resumir IA', style: TextStyle(fontSize: 11, color: Color(0xFFE0AD47), fontWeight: FontWeight.bold)),
                              onPressed: () async {
                                final t = _selected!;
                                try {
                                  final res = await widget.api.aiAssist(
                                    mode: 'ticket_summary',
                                    input: '',
                                    context: {
                                      'subject': t['subject'] ?? '',
                                      'messages': _selectedMsgs,
                                    },
                                  );
                                  if (!mounted) return;
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Resumen IA del Ticket'),
                                      content: Text((res['text'] ?? 'Sin resumen').toString()),
                                      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar'))],
                                    ),
                                  );
                                } catch (e) {
                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error IA: $e')));
                                }
                              },
                            ),
                          ),
                          ..._quickReplies.where((qr) {
                            if (_replyDraft.isEmpty) return true;
                            final q = _replyDraft.toLowerCase();
                            return qr.$1.toLowerCase().contains(q) || qr.$2.toLowerCase().contains(q);
                          }).map((qr) => Padding(
                            padding: const EdgeInsets.only(right: 6, bottom: 8),
                            child: ActionChip(
                              label: Text(qr.$1, style: const TextStyle(fontSize: 11)),
                              onPressed: () {
                                _replyCtrl.text = qr.$2;
                                _replyCtrl.selection = TextSelection.fromPosition(TextPosition(offset: qr.$2.length));
                                setState(() => _replyDraft = qr.$2);
                              },
                            ),
                          )),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _replyCtrl,
                            decoration: const InputDecoration(hintText: 'Escribe o elige una respuesta rápida...'),
                            onChanged: (v) => setState(() => _replyDraft = v.trim()),
                            onSubmitted: (_) => _sendReply(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
                          onPressed: _sendReply,
                          icon: const Icon(Icons.send, size: 16),
                          label: const Text('Enviar', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Future<void> _sendReply() async {
    final msg = _replyCtrl.text.trim();
    if (msg.isEmpty || _selected == null) return;
    _replyCtrl.clear();
    try {
      await widget.api.replyUnifiedTicket(_selected!['uid'].toString(), msg);
      if (mounted) {
        setState(() {
          _selectedMsgs = [
            ..._selectedMsgs,
            {'author': 'Equipo de Soporte', 'role': 'staff', 'text': msg},
          ];
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Respuesta enviada')));
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: _crimson, content: Text('Error enviando: ${e.toString().replaceFirst('Exception: ', '')}')),
        );
      }
    }
  }

  Future<void> _openEscalateDialog(Map<String, dynamic> t) async {
    String selectedBranch = 'Administración';
    String selectedPerson = '';
    final noteCtrl = TextEditingController();
    List<String> staffNames = ['Fundador', 'Administrador', 'Moderador'];
    try {
      final boot = await widget.api.getBootstrap();
      final list = ((boot['store']?['staff'] as List?) ?? []).map((s) => '${s['name']} (${s['rank_id']})').toList();
      if (list.isNotEmpty) staffNames = [...staffNames, ...list];
    } catch (_) {}

    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: _cardDark,
          title: const Text('Elevar / Transferir Ticket', style: TextStyle(color: _amber, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedBranch,
                  decoration: const InputDecoration(labelText: 'Rama / Categoría destino'),
                  items: const [
                    DropdownMenuItem(value: 'Soporte General', child: Text('Soporte General')),
                    DropdownMenuItem(value: 'Bugs / Desarrollo', child: Text('Bugs / Desarrollo')),
                    DropdownMenuItem(value: 'Compras / Donaciones', child: Text('Compras / Donaciones')),
                    DropdownMenuItem(value: 'Apelaciones / Sanciones', child: Text('Apelaciones / Sanciones')),
                    DropdownMenuItem(value: 'Administración', child: Text('Administración')),
                    DropdownMenuItem(value: 'Fundador / CEO', child: Text('Fundador / CEO')),
                  ],
                  onChanged: (v) => setSt(() => selectedBranch = v ?? 'Administración'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedPerson,
                  decoration: const InputDecoration(labelText: 'Asignar a persona / rol'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Sin persona específica')),
                    ...staffNames.map((n) => DropdownMenuItem(value: n, child: Text(n))),
                  ],
                  onChanged: (v) => setSt(() => selectedPerson = v ?? ''),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'Motivo o nota (opcional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
              onPressed: () async {
                await widget.api.escalateUnifiedTicket(
                  t['uid'].toString(),
                  category: selectedBranch,
                  assignedTo: selectedPerson,
                  note: noteCtrl.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket elevado / transferido')));
                _load();
              },
              child: const Text('Elevar Ticket', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

class PlayersTab extends StatefulWidget {
  final ApiClient api;
  const PlayersTab({super.key, required this.api});

  @override
  State<PlayersTab> createState() => _PlayersTabState();
}

class _PlayersTabState extends State<PlayersTab> {
  List<Map<String, dynamic>> _players = [];
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getWebOverview();
      _players = ((res['perfiles'] as List?) ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _players.where((p) {
      if (_query.isEmpty) return true;
      final hay = '${p['nombre']} ${p['correo']} ${p['discord_usuario']} ${p['id']}'.toLowerCase();
      return hay.contains(_query.toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Buscar jugador por nombre, correo o Discord...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(tooltip: 'Recargar jugadores', onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : rows.isEmpty
                  ? const Center(child: Text('No se encontraron jugadores.'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: rows.length,
                      itemBuilder: (ctx, i) {
                        final p = rows[i];
                        final nombre = (p['nombre'] ?? 'Sin nombre').toString();
                        final initial = nombre.isNotEmpty ? nombre[0].toUpperCase() : '?';
                        final vehCount = (p['vehiculos_comprados'] is Map) ? (p['vehiculos_comprados'] as Map).length : 0;
                        final mapCount = (p['mapas_comprados'] is List) ? (p['mapas_comprados'] as List).length : 0;
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: InkWell(
                            onTap: () => _openPlayerEditor(p),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 21,
                                  backgroundColor: kAmber.withAlpha(35),
                                  child: Text(initial, style: const TextStyle(color: kAmber, fontWeight: FontWeight.w800, fontSize: 16)),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                          const SizedBox(width: 8),
                                          if (p['pase_elite_activo'] == true) const StatusPill(label: 'ÉLITE', color: kAmber),
                                          const SizedBox(width: 6),
                                          StatusPill(label: 'Nv.${p['nivel'] ?? 0}', color: kBlue),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        children: [
                                          StatusPill(label: '🪙 ${p['monedas'] ?? 0}', color: kAmber),
                                          StatusPill(label: '💎 ${p['esmeraldas'] ?? 0}', color: kGreen),
                                          StatusPill(label: '🚛 $vehCount', color: Colors.white70),
                                          StatusPill(label: '🗺️ $mapCount', color: Colors.white70),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                GlassButton(
                                  onPressed: () => _openPlayerEditor(p),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [Icon(Icons.tune), SizedBox(width: 6), Text('Fondos / Inv.')],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Future<void> _openPlayerEditor(Map<String, dynamic> p) async {
    final coinsCtrl = TextEditingController(text: '${p['monedas'] ?? 0}');
    final gemsCtrl = TextEditingController(text: '${p['esmeraldas'] ?? 0}');
    final levelCtrl = TextEditingController(text: '${p['nivel'] ?? 0}');
    final expCtrl = TextEditingController(text: '${p['experiencia'] ?? 0}');
    final roleCtrl = TextEditingController(text: '${p['role'] ?? 'usuario'}');
    final vehCtrl = TextEditingController();
    final mapCtrl = TextEditingController();
    final itemCtrl = TextEditingController();

    final vehicles = Map<String, dynamic>.from((p['vehiculos_comprados'] as Map?) ?? {});
    final maps = List<dynamic>.from((p['mapas_comprados'] as List?) ?? []);
    final licenses = Map<String, dynamic>.from((p['licencias'] as Map?) ?? {});
    final webData = Map<String, dynamic>.from((p['web_data'] as Map?) ?? {});
    final items = List<dynamic>.from((webData['items'] as List?) ?? []);
    bool elite = p['pase_elite_activo'] == true;
    String betaStatus = (p['beta_tester_status'] ?? '').toString();

    const licLabels = [
      ('automovil', 'Automóvil'),
      ('camion', 'Camión'),
      ('carga_delicada', 'Carga Delicada'),
      ('carga_sobredimensionada', 'Sobredimensionada'),
      ('c1', 'C1'),
      ('c2', 'C2'),
      ('c3', 'C3'),
    ];

    void addCoins(int delta) {
      final cur = int.tryParse(coinsCtrl.text) ?? 0;
      coinsCtrl.text = '${(cur + delta).clamp(0, 999999999)}';
    }

    void addGems(int delta) {
      final cur = int.tryParse(gemsCtrl.text) ?? 0;
      gemsCtrl.text = '${(cur + delta).clamp(0, 999999999)}';
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => DefaultTabController(
          length: 3,
          child: AlertDialog(
            backgroundColor: _cardDark,
            title: Text('${p['nombre'] ?? p['id']}', style: const TextStyle(color: _amber, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 540,
              height: 430,
              child: Column(
                children: [
                  const TabBar(
                    labelColor: _amber,
                    unselectedLabelColor: Colors.white60,
                    indicatorColor: _amber,
                    tabs: [
                      Tab(text: '💰 Fondos'),
                      Tab(text: '⭐ Progreso'),
                      Tab(text: '🎒 Inventario'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: TabBarView(
                      children: [
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(controller: coinsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monedas (🪙)')),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final d in [10000, 50000, 100000, -10000])
                                    ActionChip(
                                      label: Text(d > 0 ? '+${d ~/ 1000}k' : '${d ~/ 1000}k'),
                                      onPressed: () => setSt(() => addCoins(d)),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              TextField(controller: gemsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Esmeraldas (💎)')),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final d in [10, 50, 100, -10])
                                    ActionChip(
                                      label: Text(d > 0 ? '+$d 💎' : '$d 💎'),
                                      onPressed: () => setSt(() => addGems(d)),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: levelCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nivel'))),
                                  const SizedBox(width: 10),
                                  Expanded(child: TextField(controller: expCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Experiencia'))),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: roleCtrl, decoration: const InputDecoration(labelText: 'Rol'))),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      value: ['pendiente', 'aprobado', 'rechazado'].contains(betaStatus) ? betaStatus : '',
                                      decoration: const InputDecoration(labelText: 'Beta Tester'),
                                      items: const [
                                        DropdownMenuItem(value: '', child: Text('Ninguno')),
                                        DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                                        DropdownMenuItem(value: 'aprobado', child: Text('Aprobado')),
                                        DropdownMenuItem(value: 'rechazado', child: Text('Rechazado')),
                                      ],
                                      onChanged: (v) => setSt(() => betaStatus = v ?? ''),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Pase Élite Activo'),
                                value: elite,
                                onChanged: (v) => setSt(() => elite = v),
                              ),
                              const Divider(height: 20),
                              const Text('Licencias', style: TextStyle(color: _amber, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: licLabels.map((e) {
                                  final active = licenses[e.$1] == true;
                                  return FilterChip(
                                    label: Text(e.$2),
                                    selected: active,
                                    selectedColor: _amber.withAlpha(70),
                                    onSelected: (v) => setSt(() => licenses[e.$1] = v),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('Vehículos', style: TextStyle(color: _amber, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: vehicles.keys.map((k) => Chip(label: Text(k), onDeleted: () => setSt(() => vehicles.remove(k)))).toList(),
                              ),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: vehCtrl, decoration: const InputDecoration(hintText: 'ID de vehículo'))),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle, color: _amber),
                                    onPressed: () {
                                      final v = vehCtrl.text.trim();
                                      if (v.isEmpty) return;
                                      setSt(() => vehicles[v] = true);
                                      vehCtrl.clear();
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Text('Mapas', style: TextStyle(color: _amber, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: maps.map((m) => Chip(label: Text('$m'), onDeleted: () => setSt(() => maps.remove(m)))).toList(),
                              ),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: mapCtrl, decoration: const InputDecoration(hintText: 'ID de mapa'))),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle, color: _amber),
                                    onPressed: () {
                                      final v = mapCtrl.text.trim();
                                      if (v.isEmpty) return;
                                      setSt(() => maps.add(v));
                                      mapCtrl.clear();
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Text('Items / Accesorios', style: TextStyle(color: _amber, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: items.map((it) => Chip(label: Text('$it'), onDeleted: () => setSt(() => items.remove(it)))).toList(),
                              ),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: itemCtrl, decoration: const InputDecoration(hintText: 'ID de item'))),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle, color: _amber),
                                    onPressed: () {
                                      final v = itemCtrl.text.trim();
                                      if (v.isEmpty) return;
                                      setSt(() => items.add(v));
                                      itemCtrl.clear();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
                onPressed: () async {
                  webData['items'] = items;
                  await widget.api.updatePlayer(p['id'].toString(), {
                    'monedas': int.tryParse(coinsCtrl.text) ?? 0,
                    'esmeraldas': int.tryParse(gemsCtrl.text) ?? 0,
                    'nivel': int.tryParse(levelCtrl.text) ?? 0,
                    'experiencia': int.tryParse(expCtrl.text) ?? 0,
                    'role': roleCtrl.text.trim(),
                    'beta_tester_status': betaStatus,
                    'pase_elite_activo': elite,
                    'licencias': licenses,
                    'vehiculos_comprados': vehicles,
                    'mapas_comprados': maps,
                    'web_data': webData,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fondos e inventario guardados')));
                  }
                  _load();
                },
                child: const Text('Guardar Cambios', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServerTab extends StatefulWidget {
  final ApiClient api;
  const ServerTab({super.key, required this.api});

  @override
  State<ServerTab> createState() => _ServerTabState();
}

class _ServerTabState extends State<ServerTab> {
  Map<String, dynamic>? _live;
  Timer? _timer;
  final _annTitleCtrl = TextEditingController();
  final _annMsgCtrl = TextEditingController();
  final _chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final res = await widget.api.getLive();
      if (mounted) setState(() => _live = res);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final liveMap = (_live?['live'] as Map?) ?? {};
    final online = (liveMap['online_players'] as List?) ?? [];
    final rooms = (liveMap['rooms'] as List?) ?? [];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: Icon(Icons.circle, color: (_live?['online'] == true) ? _green : _crimson),
            title: Text(
              (_live?['online'] == true) ? 'Servidor del Juego Conectado' : 'Sin conexión al servidor',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Conectados en vivo: ${online.length} • Salas activas: ${rooms.length} (auto-actualiza cada 10s)'),
            trailing: IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_alt_outlined, color: _green, size: 18),
                    const SizedBox(width: 8),
                    Text('Jugadores dentro del Juego (${online.length})', style: const TextStyle(fontWeight: FontWeight.bold, color: _amber, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 10),
                if (online.isEmpty)
                  const Text('No hay jugadores conectados en este momento.', style: TextStyle(color: Colors.white60))
                else
                  for (final raw in online)
                    Builder(builder: (_) {
                      final p = (raw as Map?) ?? {};
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: _panelDark,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _frostBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, color: _green, size: 10),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${p['name'] ?? 'Conductor'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text(
                                    'Nv.${p['level'] ?? 0} • ${p['status'] ?? 'En línea'}${(p['discord'] != null && p['discord'].toString().isNotEmpty) ? ' • @${p['discord']}' : ''}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            if ((p['provider'] ?? '').toString().isNotEmpty)
                              Chip(label: Text('${p['provider']}', style: const TextStyle(fontSize: 11))),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Advertir en pantalla',
                              icon: const Icon(Icons.warning_amber_rounded, color: _amber, size: 20),
                              onPressed: () => _openModDialog(p, 'warn'),
                            ),
                            IconButton(
                              tooltip: 'Expulsar (Kick)',
                              icon: const Icon(Icons.exit_to_app, color: _blue, size: 20),
                              onPressed: () => _openModDialog(p, 'kick'),
                            ),
                            IconButton(
                              tooltip: 'Banear',
                              icon: const Icon(Icons.block, color: _crimson, size: 20),
                              onPressed: () => _openModDialog(p, 'ban'),
                            ),
                          ],
                        ),
                      );
                    }),
              ],
            ),
          ),
        ),
        if (rooms.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Salas Multijugador Activas (${rooms.length})', style: const TextStyle(fontWeight: FontWeight.bold, color: _amber, fontSize: 15)),
                  const SizedBox(height: 8),
                  for (final r in rooms)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('• Sala ${(r as Map)['code'] ?? r['id'] ?? '—'} — ${r['players'] ?? r['player_count'] ?? '?'} jugadores', style: const TextStyle(color: Colors.white70)),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Anuncio Oficial al Juego', style: TextStyle(fontWeight: FontWeight.bold, color: _amber)),
                const SizedBox(height: 8),
                TextField(controller: _annTitleCtrl, decoration: const InputDecoration(labelText: 'Título')),
                const SizedBox(height: 8),
                TextField(controller: _annMsgCtrl, decoration: const InputDecoration(labelText: 'Mensaje')),
                const SizedBox(height: 10),
                _GlassButton(
                  onPressed: () async {
                    await widget.api.sendAnnouncement(_annTitleCtrl.text, _annMsgCtrl.text, 'importante');
                    _annTitleCtrl.clear();
                    _annMsgCtrl.clear();
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Anuncio enviado')));
                  },
                  child: const Center(child: Text('Publicar Anuncio')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Mensaje en Chat Global', style: TextStyle(fontWeight: FontWeight.bold, color: _amber)),
                const SizedBox(height: 8),
                TextField(controller: _chatCtrl, decoration: const InputDecoration(labelText: 'Mensaje de staff')),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    await widget.api.broadcastChat(_chatCtrl.text);
                    _chatCtrl.clear();
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mensaje enviado al chat')));
                  },
                  child: const Text('Enviar al Chat'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openModDialog(Map<dynamic, dynamic> p, String type) async {
    final msgCtrl = TextEditingController();
    double? durationHours = 24;
    final title = type == 'ban' ? '⛔ Banear a ${p['name']}' : (type == 'kick' ? '🚪 Kickear a ${p['name']}' : '⚠️ Advertir a ${p['name']}');
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: _cardDark,
          title: Text(title, style: const TextStyle(color: _amber, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: msgCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: type == 'warn' ? 'Mensaje en pantalla' : 'Motivo',
                    suffixIcon: IconButton(
                      tooltip: 'Mejorar redacción con IA',
                      icon: const Icon(Icons.auto_awesome, color: Color(0xFF00D2FF)),
                      onPressed: () async {
                        try {
                          final res = await widget.api.aiAssist(
                            mode: 'moderation_reason',
                            input: msgCtrl.text.trim(),
                            context: {'type': type},
                          );
                          final txt = (res['text'] ?? '').toString();
                          if (txt.isNotEmpty) msgCtrl.text = txt;
                        } catch (_) {}
                      },
                    ),
                  ),
                ),
                if (type == 'ban') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<double?>(
                    value: durationHours,
                    decoration: const InputDecoration(labelText: 'Duración del baneo'),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1 hora')),
                      DropdownMenuItem(value: 24, child: Text('24 horas (1 día)')),
                      DropdownMenuItem(value: 168, child: Text('7 días')),
                      DropdownMenuItem(value: 720, child: Text('30 días')),
                      DropdownMenuItem(value: null, child: Text('Permanente')),
                    ],
                    onChanged: (v) => setSt(() => durationHours = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            _GlassButton(
              color: type == 'ban' ? _crimson : _amber,
              onPressed: () async {
                await widget.api.sendModerationAction(
                  playerId: '${p['id']}',
                  playerName: '${p['name'] ?? 'Jugador'}',
                  type: type,
                  message: msgCtrl.text.trim().isEmpty ? 'Aviso del Staff' : msgCtrl.text.trim(),
                  durationHours: type == 'ban' ? durationHours : null,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Acción ($type) enviada a ${p['name']}')));
              },
              child: const Text('Aplicar'),
            ),
          ],
        ),
      ),
    );
  }
}

class BansTab extends StatefulWidget {
  final ApiClient api;
  const BansTab({super.key, required this.api});

  @override
  State<BansTab> createState() => _BansTabState();
}

class _BansTabState extends State<BansTab> {
  List<Map<String, dynamic>> _bans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getBans();
      _bans = ((res['bans'] as List?) ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatExp(dynamic exp) {
    if (exp == null) return 'Permanente';
    final ms = (exp as num).toInt() - DateTime.now().millisecondsSinceEpoch;
    if (ms <= 0) return 'Expirado';
    final hrs = ms / 3600000;
    if (hrs < 24) return '${hrs.toStringAsFixed(1)} horas restantes';
    return '${(hrs / 24).toStringAsFixed(1)} días restantes';
  }

  Future<void> _editBanDialog(Map<String, dynamic> b) async {
    double? durationHours = (b['duration_hours'] is num) ? (b['duration_hours'] as num).toDouble() : null;
    final reasonCtrl = TextEditingController(text: '${b['reason'] ?? ''}');
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: _cardDark,
          title: Text('Editar Baneo: ${b['name']}', style: const TextStyle(color: _amber, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Motivo')),
                const SizedBox(height: 12),
                DropdownButtonFormField<double?>(
                  value: const [1.0, 24.0, 168.0, 720.0].contains(durationHours) ? durationHours : null,
                  decoration: const InputDecoration(labelText: 'Nuevo tiempo de baneo'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1 hora')),
                    DropdownMenuItem(value: 24, child: Text('24 horas')),
                    DropdownMenuItem(value: 168, child: Text('7 días')),
                    DropdownMenuItem(value: 720, child: Text('30 días')),
                    DropdownMenuItem(value: null, child: Text('Permanente')),
                  ],
                  onChanged: (v) => setSt(() => durationHours = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            _GlassButton(
              onPressed: () async {
                await widget.api.updateBan('${b['id']}', durationHours: durationHours, reason: reasonCtrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(child: Text('Jugadores Baneados (${_bans.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _amber))),
              IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _bans.isEmpty
                  ? const Center(child: Text('No hay baneos activos.', style: TextStyle(color: Colors.white60)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: _bans.length,
                      itemBuilder: (_, i) {
                        final b = _bans[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text('${b['name'] ?? b['id']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${b['reason'] ?? ''}\n⏱️ ${_formatExp(b['expires_at'])} • Por: ${b['banned_by'] ?? 'Staff'}'),
                            isThreeLine: true,
                            trailing: Wrap(
                              spacing: 6,
                              children: [
                                OutlinedButton(onPressed: () => _editBanDialog(b), child: const Text('Tiempo')),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.black),
                                  onPressed: () async {
                                    await widget.api.unbanPlayer('${b['id']}');
                                    _load();
                                  },
                                  child: const Text('Desbanear', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class WebMediaTab extends StatefulWidget {
  final ApiClient api;
  const WebMediaTab({super.key, required this.api});

  @override
  State<WebMediaTab> createState() => _WebMediaTabState();
}

class _WebMediaTabState extends State<WebMediaTab> {
  bool _maintenance = false;
  final _maintCtrl = TextEditingController();
  final _galUrlCtrl = TextEditingController();
  final _galTitleCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await widget.api.getWebOverview();
      final vis = (res['config']?['siteVisibility'] as Map?) ?? {};
      if (mounted) {
        setState(() {
          _maintenance = vis['globalMaintenance'] == true;
          _maintCtrl.text = (vis['maintenanceMessage'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Mantenimiento de panterstudio.lat', style: TextStyle(fontWeight: FontWeight.bold, color: _amber)),
                SwitchListTile(
                  title: const Text('Modo mantenimiento global'),
                  value: _maintenance,
                  onChanged: (v) => setState(() => _maintenance = v),
                ),
                TextField(controller: _maintCtrl, decoration: const InputDecoration(labelText: 'Mensaje de mantenimiento')),
                const SizedBox(height: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
                  onPressed: () async {
                    await widget.api.updateVisibility(_maintenance, _maintCtrl.text);
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Visibilidad guardada')));
                  },
                  child: const Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Publicar Imagen en Galería Web', style: TextStyle(fontWeight: FontWeight.bold, color: _amber)),
                const SizedBox(height: 8),
                TextField(controller: _galUrlCtrl, decoration: const InputDecoration(labelText: 'URL de imagen')),
                const SizedBox(height: 8),
                TextField(controller: _galTitleCtrl, decoration: const InputDecoration(labelText: 'Título')),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    await widget.api.addMedia({
                      'collection': 'gallery_images',
                      'url': _galUrlCtrl.text,
                      'title': _galTitleCtrl.text,
                      'category': 'General',
                    });
                    _galUrlCtrl.clear();
                    _galTitleCtrl.clear();
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Imagen publicada')));
                  },
                  child: const Text('Publicar Imagen'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class BetaTestersTab extends StatefulWidget {
  final ApiClient api;
  const BetaTestersTab({super.key, required this.api});

  @override
  State<BetaTestersTab> createState() => _BetaTestersTabState();
}

class _BetaTestersTabState extends State<BetaTestersTab> {
  List<Map<String, dynamic>> _items = [];
  String _filter = 'pendiente';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _normStatus(dynamic raw) {
    final s = (raw ?? '').toString().trim().toLowerCase();
    if (s == 'approved' || s == 'aprobado' || s == 'aceptado') return 'aprobado';
    if (s == 'rejected' || s == 'rechazado') return 'rechazado';
    return 'pendiente';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getWebOverview();
      final all = ((res['perfiles'] as List?) ?? []).cast<Map<String, dynamic>>();
      _items = all.where((p) {
        final req = p['beta_tester_request'] == true;
        final st = (p['beta_tester_status'] ?? '').toString().trim();
        return req || st.isNotEmpty;
      }).toList();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(Map<String, dynamic> p, String decision) async {
    try {
      final res = await widget.api.decideBetaTester(
        p['id'].toString(),
        decision,
        discordId: (p['discord_id'] ?? '').toString(),
      );
      if (mounted) {
        String msg = decision == 'aprobado'
            ? (res['discord_role_assigned'] == true
                ? '✅ Aceptado y rol de Discord asignado'
                : '✅ Aceptado (Discord: ${res['discord_error'] ?? 'sin Discord ID o permisos'})')
            : (decision == 'rechazado' ? '❌ Solicitud rechazada' : '⏳ Movido a En Espera');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: _crimson, content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _items.where((x) => _normStatus(x['beta_tester_status']) == 'pendiente').length;
    final okCount = _items.where((x) => _normStatus(x['beta_tester_status']) == 'aprobado').length;
    final noCount = _items.where((x) => _normStatus(x['beta_tester_status']) == 'rechazado').length;

    final filtered = _items.where((x) => _filter == 'todos' || _normStatus(x['beta_tester_status']) == _filter).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in [
                        ('pendiente', '🟡 En Espera ($pendingCount)'),
                        ('aprobado', '🟢 Aceptados ($okCount)'),
                        ('rechazado', '🔴 Rechazados ($noCount)'),
                        ('todos', 'Todos (${_items.length})'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(f.$2),
                            selected: _filter == f.$1,
                            selectedColor: _amber,
                            labelStyle: TextStyle(color: _filter == f.$1 ? Colors.black : Colors.white, fontWeight: FontWeight.w600),
                            onSelected: (_) => setState(() => _filter = f.$1),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(tooltip: 'Actualizar', onPressed: _load, icon: const Icon(Icons.refresh)),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? const Center(child: Text('No hay solicitudes en esta categoría.', style: TextStyle(color: Colors.white60)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final p = filtered[i];
                        final st = _normStatus(p['beta_tester_status']);
                        final stColor = st == 'aprobado' ? _green : (st == 'rechazado' ? _crimson : _amber);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${p['nombre'] ?? 'Usuario'} (${p['discord_usuario'] ?? ''})',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: stColor.withAlpha(35),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: stColor.withAlpha(140)),
                                      ),
                                      child: Text(st.toUpperCase(), style: TextStyle(color: stColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if ((p['beta_tester_device'] ?? '').toString().isNotEmpty || (p['beta_tester_ram'] ?? '').toString().isNotEmpty)
                                  Text('📱 ${p['beta_tester_device'] ?? ''} • RAM: ${p['beta_tester_ram'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                if ((p['beta_tester_why'] ?? '').toString().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text('${p['beta_tester_why']}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                ],
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    if (st != 'aprobado')
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.black),
                                        onPressed: () => _decide(p, 'aprobado'),
                                        icon: const Icon(Icons.check, size: 16),
                                        label: const Text('Aceptar (+ Rol Discord)', style: TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                    if (st != 'rechazado')
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(foregroundColor: _crimson, side: const BorderSide(color: _crimson)),
                                        onPressed: () => _decide(p, 'rechazado'),
                                        icon: const Icon(Icons.close, size: 16),
                                        label: const Text('Rechazar'),
                                      ),
                                    if (st != 'pendiente')
                                      OutlinedButton.icon(
                                        onPressed: () => _decide(p, 'pendiente'),
                                        icon: const Icon(Icons.hourglass_empty, size: 16),
                                        label: const Text('En Espera'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class StaffTab extends StatefulWidget {
  final ApiClient api;
  const StaffTab({super.key, required this.api});

  @override
  State<StaffTab> createState() => _StaffTabState();
}

class _StaffTabState extends State<StaffTab> {
  List<Map<String, dynamic>> _staff = [];
  List<Map<String, dynamic>> _ranks = [];
  bool _loading = true;

  static const _permLabels = [
    ('tickets', 'Ver Centro de Tickets'),
    ('tickets_juego', 'Tickets: Juego'),
    ('tickets_discord', 'Tickets: Discord'),
    ('tickets_reportes', 'Tickets: Reportes Update'),
    ('tickets_web', 'Tickets: Web'),
    ('jugadores', 'Jugadores & Fondos'),
    ('comunidad', 'Servidor & Anuncios'),
    ('webadmin', 'Web & Galería'),
    ('staff', 'Gestionar Staff'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getBootstrap();
      final store = (res['store'] as Map?) ?? {};
      _staff = ((store['staff'] as List?) ?? []).cast<Map<String, dynamic>>();
      _ranks = ((store['ranks'] as List?) ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addStaffDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final discordCtrl = TextEditingController();
    String rankId = 'moderador';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: _cardDark,
          title: const Text('Autorizar Staff por Correo', style: TextStyle(color: _amber, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nombre visible')),
                const SizedBox(height: 10),
                TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Correo (el mismo de su Discord)')),
                const SizedBox(height: 10),
                TextField(controller: discordCtrl, decoration: const InputDecoration(labelText: 'Usuario Discord (opcional)')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: rankId,
                  decoration: const InputDecoration(labelText: 'Rol asignado'),
                  items: const [
                    DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
                    DropdownMenuItem(value: 'moderador', child: Text('Moderador')),
                    DropdownMenuItem(value: 'ayudante', child: Text('Ayudante')),
                  ],
                  onChanged: (v) => setSt(() => rankId = v ?? 'moderador'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
              onPressed: () async {
                try {
                  await widget.api.createStaff(
                    nameCtrl.text.trim(),
                    emailCtrl.text.trim(),
                    rankId,
                    discord: discordCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Staff autorizado. Ya puede entrar con Discord.')));
                  _load();
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                }
              },
              child: const Text('Autorizar', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editRankDialog(Map<String, dynamic> rank) async {
    final perms = ((rank['permissions'] as List?) ?? []).map((e) => e.toString()).toSet();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: _cardDark,
          title: Text('Permisos: ${rank['name']}', style: const TextStyle(color: _amber, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _permLabels.map((p) {
                  final has = perms.contains(p.$1);
                  return CheckboxListTile(
                    value: has,
                    title: Text(p.$2, style: const TextStyle(fontSize: 14)),
                    onChanged: (v) => setSt(() {
                      if (v == true) {
                        perms.add(p.$1);
                      } else {
                        perms.remove(p.$1);
                      }
                    }),
                  );
                }).toList(),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
              onPressed: () async {
                await widget.api.updateRankPermissions(rank['id'].toString(), perms.toList());
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Guardar Permisos'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Equipo Autorizado (Login con Discord)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _amber))),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: _amber, foregroundColor: Colors.black),
              onPressed: _addStaffDialog,
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Agregar Correo'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final u in _staff)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${u['name']} (${u['rank_id']})', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${u['email']}${u['discord'] != null && u['discord'].toString().isNotEmpty ? ' • Discord: ${u['discord']}' : ''}'),
              trailing: u['is_owner'] == true
                  ? const Chip(label: Text('FUNDADOR', style: TextStyle(fontSize: 10)))
                  : IconButton(
                      icon: const Icon(Icons.delete_outline, color: _crimson),
                      onPressed: () async {
                        await widget.api.deleteStaff(u['id'].toString());
                        _load();
                      },
                    ),
            ),
          ),
        const SizedBox(height: 18),
        const Text('División de Permisos y Tickets por Rol', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _amber)),
        const SizedBox(height: 8),
        for (final r in _ranks.where((x) => x['id'] != 'fundador'))
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${r['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${((r['permissions'] as List?) ?? []).length} permisos activos'),
              trailing: OutlinedButton(
                onPressed: () => _editRankDialog(r),
                child: const Text('Configurar'),
              ),
            ),
          ),
      ],
    );
  }
}
