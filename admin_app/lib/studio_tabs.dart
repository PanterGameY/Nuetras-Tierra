import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'api_client.dart';
import 'ui_theme.dart';

// =============================================================================
// LIVEOPS & CÓDIGOS PROMOCIONALES
// =============================================================================

class LiveOpsTab extends StatefulWidget {
  final ApiClient api;
  const LiveOpsTab({super.key, required this.api});

  @override
  State<LiveOpsTab> createState() => _LiveOpsTabState();
}

class _LiveOpsTabState extends State<LiveOpsTab> {
  List<dynamic> _codes = [];
  bool _loading = true;
  final _codeCtrl = TextEditingController();
  final _coinsCtrl = TextEditingController(text: '5000');
  final _emeraldsCtrl = TextEditingController(text: '10');
  final _usesCtrl = TextEditingController(text: '100');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _coinsCtrl.dispose();
    _emeraldsCtrl.dispose();
    _usesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getCodes();
      if (mounted) setState(() => _codes = (res['codes'] as List?) ?? []);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error LiveOps: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createCode() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    try {
      await widget.api.createCode(
        code: code,
        monedas: int.tryParse(_coinsCtrl.text.trim()) ?? 0,
        esmeraldas: int.tryParse(_emeraldsCtrl.text.trim()) ?? 0,
        maxUses: int.tryParse(_usesCtrl.text.trim()) ?? 100,
      );
      _codeCtrl.clear();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error creando código: $e')));
      }
    }
  }

  Future<void> _deleteCode(String code) async {
    try {
      await widget.api.deleteCode(code);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error eliminando código: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Icon(Icons.card_giftcard_outlined, color: kAmber, size: 26),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('LiveOps & Códigos Promocionales', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 14),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Crear Código Canjeable', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kAmber)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 200,
                    child: TextField(
                      controller: _codeCtrl,
                      decoration: const InputDecoration(labelText: 'Código (ej: PANTER2026)', isDense: true),
                    ),
                  ),
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _coinsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Monedas', isDense: true),
                    ),
                  ),
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _emeraldsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Esmeraldas', isDense: true),
                    ),
                  ),
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _usesCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Usos máx.', isDense: true),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _createCode,
                    icon: const Icon(Icons.add),
                    label: const Text('Crear'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (_codes.isEmpty)
          const Text('No hay códigos creados.', style: TextStyle(color: Color(0xFFC7CFD9)))
        else
          ..._codes.map((raw) {
            final item = Map<String, dynamic>.from(raw as Map);
            final d = Map<String, dynamic>.from((item['datos'] as Map?) ?? item);
            final code = (d['codigo'] ?? item['doc_id'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kCardGlass,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kFrostBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(code, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kAmber)),
                        const SizedBox(height: 4),
                        Text(
                          'Monedas: ${d['monedas'] ?? 0} • Esmeraldas: ${d['esmeraldas'] ?? 0} • Usos: ${d['usos_actuales'] ?? 0}/${d['max_usos'] ?? 100}',
                          style: const TextStyle(fontSize: 13, color: Color(0xFFC7CFD9)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _deleteCode(code),
                    icon: const Icon(Icons.delete_outline, color: kCrimson),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

// =============================================================================
// VPS & SEGURIDAD (TELEMETRÍA CON GRÁFICAS)
// =============================================================================

class InfraTab extends StatefulWidget {
  final ApiClient api;
  const InfraTab({super.key, required this.api});

  @override
  State<InfraTab> createState() => _InfraTabState();
}

class _InfraTabState extends State<InfraTab> {
  Map<String, dynamic> _metrics = {};
  List<dynamic> _sessions = [];
  final List<double> _cpuHistory = [];
  final List<double> _ramHistory = [];
  bool _loading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final res = await widget.api.getVpsMetrics();
      List<dynamic> sess = _sessions;
      try {
        final sRes = await widget.api.getSessions();
        sess = (sRes['sessions'] as List?) ?? [];
      } catch (_) {}
      if (!mounted) return;
      final cores = ((res['cpu_cores'] as num?) ?? 1).toDouble().clamp(1, 64);
      final loads = (res['load_avg'] as List?) ?? [0];
      final load1 = loads.isNotEmpty ? ((loads.first as num?) ?? 0).toDouble() : 0.0;
      final cpuPct = ((load1 / cores) * 100).clamp(0.0, 100.0);
      final totalMem = ((res['mem_total_mb'] as num?) ?? 1).toDouble().clamp(1, 1048576);
      final usedMem = ((res['mem_used_mb'] as num?) ?? 0).toDouble();
      final ramPct = ((usedMem / totalMem) * 100).clamp(0.0, 100.0);
      setState(() {
        _metrics = res;
        _sessions = sess;
        _cpuHistory.add(cpuPct);
        _ramHistory.add(ramPct);
        if (_cpuHistory.length > 24) _cpuHistory.removeAt(0);
        if (_ramHistory.length > 24) _ramHistory.removeAt(0);
      });
    } catch (e) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error VPS: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _parseDiskPct() {
    final line = (_metrics['disk_summary'] ?? '').toString();
    final m = RegExp(r'(\d+)%').firstMatch(line);
    if (m != null) return double.tryParse(m.group(1) ?? '0') ?? 0;
    return 0;
  }

  Future<void> _restart(String svc) async {
    try {
      final res = await widget.api.restartVpsService(svc);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text((res['message'] ?? 'Reiniciando $svc').toString())),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _revoke(String prefix) async {
    try {
      await widget.api.revokeSession(prefix);
      await _load(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cpuPct = _cpuHistory.isNotEmpty ? _cpuHistory.last : 0.0;
    final ramPct = _ramHistory.isNotEmpty ? _ramHistory.last : 0.0;
    final diskPct = _parseDiskPct();
    final services = Map<String, dynamic>.from((_metrics['services'] as Map?) ?? {});
    final uptimeHours = (((_metrics['uptime_sec'] as num?) ?? 0) / 3600).toStringAsFixed(1);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Icon(Icons.dns_outlined, color: kAmber, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text('VPS & Seguridad • Uptime ${uptimeHours}h', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
            IconButton(onPressed: () => _load(), icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading && _metrics.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else ...[
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _RingGaugeCard(
                title: 'CPU',
                percent: cpuPct,
                subtitle: '${_metrics['cpu_cores'] ?? 1} vCPU',
                color: kAmber,
              ),
              _RingGaugeCard(
                title: 'RAM',
                percent: ramPct,
                subtitle: '${_metrics['mem_used_mb'] ?? 0}/${_metrics['mem_total_mb'] ?? 0} MB',
                color: const Color(0xFF4FC3F7),
              ),
              _RingGaugeCard(
                title: 'Disco',
                percent: diskPct,
                subtitle: 'Partición /',
                color: const Color(0xFF66BB6A),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tendencia en Tiempo Real (CPU vs RAM)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SparklinePainter(_cpuHistory, _ramHistory),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Estado de Servicios', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ...services.entries.map((e) {
                  final active = e.value.toString() == 'active';
                  final canRestart = e.key == 'nt-dedicated' || e.key == 'nt-signaling';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(Icons.circle, size: 11, color: active ? const Color(0xFF66BB6A) : kCrimson),
                        const SizedBox(width: 10),
                        Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600))),
                        Text(e.value.toString(), style: TextStyle(color: active ? const Color(0xFF66BB6A) : kCrimson)),
                        if (canRestart) ...[
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: () => _restart(e.key),
                            child: const Text('Reiniciar'),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          if (_sessions.isNotEmpty) ...[
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sesiones Activas del Panel', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._sessions.map((raw) {
                    final s = Map<String, dynamic>.from(raw as Map);
                    final prefix = (s['prefix'] ?? '').toString();
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${s['name'] ?? 'Staff'} (${s['rank_id'] ?? ''})'),
                      subtitle: Text('Expira: ${s['expires_at'] ?? ''}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.logout, color: kCrimson),
                        onPressed: () => _revoke(prefix),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _RingGaugeCard extends StatelessWidget {
  final String title;
  final double percent;
  final String subtitle;
  final Color color;
  const _RingGaugeCard({required this.title, required this.percent, required this.subtitle, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCardGlass,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kFrostBorder),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: CustomPaint(
              painter: _RingPainter(percent, color),
              child: Center(
                child: Text('${percent.round()}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFFC7CFD9))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double percent;
  final Color color;
  _RingPainter(this.percent, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 5;
    final bgPaint = Paint()
      ..color = const Color(0x26C7CFD9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);
    final sweep = (percent.clamp(0, 100) / 100) * math.pi * 2;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -math.pi / 2, sweep, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.percent != percent || old.color != color;
}

class _SparklinePainter extends CustomPainter {
  final List<double> cpu;
  final List<double> ram;
  _SparklinePainter(this.cpu, this.ram);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()..color = const Color(0x1EC7CFD9)..strokeWidth = 1;
    for (int i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    _drawSeries(canvas, size, cpu, kAmber);
    _drawSeries(canvas, size, ram, const Color(0xFF4FC3F7));
  }

  void _drawSeries(Canvas canvas, Size size, List<double> pts, Color color) {
    if (pts.isEmpty) return;
    final path = Path();
    final fill = Path();
    final step = pts.length > 1 ? size.width / (pts.length - 1) : size.width;
    for (int i = 0; i < pts.length; i++) {
      final x = i * step;
      final y = size.height - (pts[i].clamp(0, 100) / 100) * (size.height - 8) - 4;
      if (i == 0) {
        path.moveTo(x, y);
        fill.moveTo(x, size.height);
        fill.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fill.lineTo(x, y);
      }
    }
    fill.lineTo((pts.length - 1) * step, size.height);
    fill.close();
    canvas.drawPath(fill, Paint()..color = color.withAlpha(28)..style = PaintingStyle.fill);
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.4..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) => true;
}

// =============================================================================
// NOTIFICACIONES GLOBALES (WEB + JUEGO)
// =============================================================================

class NotificationsTab extends StatefulWidget {
  final ApiClient api;
  const NotificationsTab({super.key, required this.api});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  List<dynamic> _items = [];
  bool _loading = true;
  bool _submitting = false;

  final _titleCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();
  String _badge = 'ACTUALIZACIÓN';
  bool _playSound = true;
  bool _showOnWeb = true;
  bool _showOnGame = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    _imgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getNotifications();
      if (mounted) {
        setState(() => _items = (res['notifications'] as List?) ?? []);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cargando notificaciones: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final title = _titleCtrl.text.trim();
    final msg = _msgCtrl.text.trim();
    if (title.isEmpty || msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe un título y un mensaje.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.api.createNotification(
        title: title,
        message: msg,
        imageUrl: _imgCtrl.text.trim(),
        badge: _badge,
        playSound: _playSound,
        showOnWeb: _showOnWeb,
        showOnGame: _showOnGame,
      );
      _titleCtrl.clear();
      _msgCtrl.clear();
      _imgCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notificación publicada en Web y Juego')),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error publicando: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _toggle(String id, bool active) async {
    try {
      await widget.api.toggleNotification(id, active);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cambiando estado: $e')),
        );
      }
    }
  }

  Future<void> _delete(String id) async {
    try {
      await widget.api.deleteNotification(id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error eliminando: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Icon(Icons.notifications_active_outlined, color: Color(0xFFE0AD47), size: 26),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Notificaciones Globales (Web & Juego)',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              tooltip: 'Recargar',
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Publica anuncios grandes con imagen, sonido y botón de cierre que aparecen al entrar a panterstudio.lat y al iniciar Nuestra Tierra 2.0.',
          style: TextStyle(color: Color(0xFFC7CFD9), fontSize: 13),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xE6171A1F),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x38C7CFD9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nueva Notificación',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFE0AD47)),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: _badge,
                      decoration: const InputDecoration(
                        labelText: 'Etiqueta / Tipo',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'ACTUALIZACIÓN', child: Text('ACTUALIZACIÓN')),
                        DropdownMenuItem(value: 'EVENTO', child: Text('EVENTO')),
                        DropdownMenuItem(value: 'MANTENIMIENTO', child: Text('MANTENIMIENTO')),
                        DropdownMenuItem(value: 'ANUNCIO', child: Text('ANUNCIO')),
                      ],
                      onChanged: (v) => setState(() => _badge = v ?? 'ANUNCIO'),
                    ),
                  ),
                  SizedBox(
                    width: 420,
                    child: TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Título del anuncio',
                        hintText: 'Ej: ¡Nueva Actualización 2.4 Disponible!',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Mensaje',
                  hintText: 'Describe las novedades del evento o actualización...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _imgCtrl,
                decoration: const InputDecoration(
                  labelText: 'URL de imagen del evento (opcional, https://...)',
                  hintText: 'https://panterstudio.lat/assets/...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 18,
                runSpacing: 6,
                children: [
                  FilterChip(
                    label: const Text('Mostrar en Web'),
                    selected: _showOnWeb,
                    onSelected: (v) => setState(() => _showOnWeb = v),
                  ),
                  FilterChip(
                    label: const Text('Mostrar en Juego'),
                    selected: _showOnGame,
                    onSelected: (v) => setState(() => _showOnGame = v),
                  ),
                  FilterChip(
                    label: const Text('Reproducir Sonido'),
                    selected: _playSound,
                    onSelected: (v) => setState(() => _playSound = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () async {
                            final idea = '${_titleCtrl.text.trim()} ${_msgCtrl.text.trim()}'.trim();
                            try {
                              final res = await widget.api.aiAssist(mode: 'notification', input: idea);
                              final d = Map<String, dynamic>.from((res['data'] as Map?) ?? {});
                              if (mounted) {
                                setState(() {
                                  if ((d['title'] ?? '').toString().isNotEmpty) _titleCtrl.text = d['title'].toString();
                                  if ((d['message'] ?? '').toString().isNotEmpty) _msgCtrl.text = d['message'].toString();
                                  final b = (d['badge'] ?? '').toString();
                                  if (['ACTUALIZACIÓN', 'EVENTO', 'MANTENIMIENTO', 'ANUNCIO'].contains(b)) _badge = b;
                                });
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error IA: $e')));
                              }
                            }
                          },
                    icon: const Icon(Icons.auto_awesome, color: Color(0xFF00D2FF)),
                    label: const Text('Redactar con IA'),
                  ),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _create,
                    icon: _submitting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.campaign_outlined),
                    label: Text(_submitting ? 'Publicando...' : 'Publicar Notificación'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Historial y Notificaciones Activas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (_items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('No hay notificaciones creadas aún.', style: TextStyle(color: Color(0xFFC7CFD9))),
          )
        else
          ..._items.map((raw) {
            final n = Map<String, dynamic>.from(raw as Map);
            final id = (n['id'] ?? '').toString();
            final active = n['active'] == true;
            final img = (n['image_url'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xE6171A1F),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: active ? const Color(0x99E0AD47) : const Color(0x33C7CFD9),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (img.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          img,
                          width: 96,
                          height: 68,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            width: 96,
                            height: 68,
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: active ? const Color(0x33E0AD47) : const Color(0x22C7CFD9),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${n['badge'] ?? 'ANUNCIO'} • ${active ? 'ACTIVA' : 'PAUSADA'}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: active ? const Color(0xFFE0AD47) : const Color(0xFFC7CFD9),
                                ),
                              ),
                            ),
                            if (n['show_on_web'] != false)
                              const Text('🌐 Web', style: TextStyle(fontSize: 11, color: Color(0xFFC7CFD9))),
                            if (n['show_on_game'] != false)
                              const Text('🎮 Juego', style: TextStyle(fontSize: 11, color: Color(0xFFC7CFD9))),
                            if (n['play_sound'] != false)
                              const Text('🔊 Sonido', style: TextStyle(fontSize: 11, color: Color(0xFFC7CFD9))),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (n['title'] ?? '').toString(),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (n['message'] ?? '').toString(),
                          style: const TextStyle(fontSize: 13, color: Color(0xFFC7CFD9)),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Switch(
                        value: active,
                        onChanged: (v) => _toggle(id, v),
                      ),
                      IconButton(
                        onPressed: () => _delete(id),
                        icon: const Icon(Icons.delete_outline, color: Color(0xFFC74742)),
                        tooltip: 'Eliminar',
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

// =============================================================================
// NOVEDADES & ACTUALIZACIONES CON IA (SISTEMA UNIFICADO)
// =============================================================================

class UpdatesAiTab extends StatefulWidget {
  final ApiClient api;
  const UpdatesAiTab({super.key, required this.api});

  @override
  State<UpdatesAiTab> createState() => _UpdatesAiTabState();
}

class _UpdatesAiTabState extends State<UpdatesAiTab> {
  List<dynamic> _updates = [];
  bool _loading = true;
  bool _generating = false;
  bool _publishing = false;
  bool _alsoNotify = false;

  final _notesCtrl = TextEditingController();
  final _versionCtrl = TextEditingController(text: 'v2.1');
  String _category = 'Actualización';
  final _titleCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _versionCtrl.dispose();
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _bodyCtrl.dispose();
    _imgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getUpdates();
      if (mounted) setState(() => _updates = (res['updates'] as List?) ?? []);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando novedades: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _generateWithAi() async {
    final notes = _notesCtrl.text.trim();
    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escribe unas notas rápidas para que la IA redacte la actualización.')),
      );
      return;
    }
    setState(() => _generating = true);
    try {
      final res = await widget.api.generateUpdateAiDraft(
        notes: notes,
        version: _versionCtrl.text.trim().isEmpty ? 'v2.0' : _versionCtrl.text.trim(),
        category: _category,
      );
      final draft = Map<String, dynamic>.from((res['draft'] as Map?) ?? {});
      setState(() {
        _titleCtrl.text = (draft['title'] ?? '').toString();
        _summaryCtrl.text = (draft['summary'] ?? '').toString();
        _bodyCtrl.text = (draft['body'] ?? '').toString();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Borrador generado (${res['ai_provider'] ?? 'IA'}). Revísalo y publica.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error generando con IA: $e')));
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _publish() async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Título y contenido son obligatorios.')),
      );
      return;
    }
    setState(() => _publishing = true);
    try {
      await widget.api.createUpdate(
        title: title,
        summary: _summaryCtrl.text.trim(),
        body: body,
        version: _versionCtrl.text.trim(),
        category: _category,
        imageUrl: _imgCtrl.text.trim(),
      );
      if (_alsoNotify) {
        await widget.api.createNotification(
          title: title,
          message: _summaryCtrl.text.trim().isNotEmpty ? _summaryCtrl.text.trim() : body,
          imageUrl: _imgCtrl.text.trim(),
          badge: _category.toUpperCase(),
          playSound: true,
          showOnWeb: true,
          showOnGame: true,
        );
      }
      _notesCtrl.clear();
      _titleCtrl.clear();
      _summaryCtrl.clear();
      _bodyCtrl.clear();
      _imgCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Actualización publicada en panterstudio.lat/actualizaciones')),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error publicando: $e')));
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _delete(String id) async {
    try {
      await widget.api.deleteUpdate(id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error eliminando: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            const Icon(Icons.auto_awesome_outlined, color: Color(0xFF00D2FF), size: 26),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Novedades & Actualizaciones con IA',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Sistema unificado sin bots externos: escribe puntos clave, genera la nota profesional con IA (formato Discord **) y publícala directo en la web.',
          style: TextStyle(color: Color(0xFFC7CFD9), fontSize: 13),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('1. Asistente de Redacción IA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF00D2FF))),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 160,
                    child: TextField(
                      controller: _versionCtrl,
                      decoration: const InputDecoration(labelText: 'Versión', isDense: true),
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: const InputDecoration(labelText: 'Categoría', isDense: true),
                      items: const [
                        DropdownMenuItem(value: 'Actualización', child: Text('Actualización')),
                        DropdownMenuItem(value: 'Editor 3D', child: Text('Editor 3D')),
                        DropdownMenuItem(value: 'Vehículos', child: Text('Vehículos')),
                        DropdownMenuItem(value: 'Correcciones', child: Text('Correcciones')),
                      ],
                      onChanged: (v) => setState(() => _category = v ?? 'Actualización'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notas rápidas del equipo (la IA las estructurará)',
                  hintText: 'Ej: Nuevo trabajo de mensajero\nMejoras en el editor de mapas .ntmap\nCorrección de colisiones en muelle',
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _generating ? null : _generateWithAi,
                  icon: _generating
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_awesome),
                  label: Text(_generating ? 'Redactando...' : 'Redactar con IA'),
                ),
              ),
              const Divider(height: 28),
              const Text('2. Vista / Edición Final', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kAmber)),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Título de la actualización', isDense: true),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _summaryCtrl,
                decoration: const InputDecoration(labelText: 'Resumen corto (para tarjetas)', isDense: true),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyCtrl,
                maxLines: 7,
                decoration: const InputDecoration(labelText: 'Contenido completo (soporta **negrita**, listas, ## títulos)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _imgCtrl,
                decoration: const InputDecoration(labelText: 'URL de imagen destacada (opcional)', isDense: true),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enviar también como Notificación Global (Web + Juego)', style: TextStyle(fontSize: 13)),
                value: _alsoNotify,
                onChanged: (v) => setState(() => _alsoNotify = v),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _publishing ? null : _publish,
                  icon: _publishing
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.publish),
                  label: Text(_publishing ? 'Publicando...' : 'Publicar Actualización'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Historial Publicado', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (_updates.isEmpty)
          const Text('Aún no hay actualizaciones publicadas en el nuevo sistema.', style: TextStyle(color: Color(0xFFC7CFD9)))
        else
          ..._updates.map((raw) {
            final u = Map<String, dynamic>.from(raw as Map);
            final id = (u['id'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kCardGlass,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kFrostBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${u['version'] ?? ''} • ${u['category'] ?? ''}', style: const TextStyle(fontSize: 11, color: Color(0xFF00D2FF), fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text((u['title'] ?? '').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        if ((u['summary'] ?? '').toString().isNotEmpty)
                          Text((u['summary'] ?? '').toString(), style: const TextStyle(fontSize: 12, color: Color(0xFFC7CFD9))),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _delete(id),
                    icon: const Icon(Icons.delete_outline, color: kCrimson),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
