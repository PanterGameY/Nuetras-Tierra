class_name AntiCheatTimeAndPhysics
extends Node

## Modulo anti-speedhack, anti-manipulacion de reloj (para recompensas diarias)
## y deteccion de teletransporte / velocidad imposible en jugadores y vehiculos.

signal anomalia_tiempo_detectada(tipo: String, detalle: String)
signal anomalia_movimiento_detectada(nodo_nombre: String, velocidad_mps: float, distancia: float)

var _ultimo_ticks_msec: int = 0
var _ultimo_unix_sistema: float = 0.0
var _desfase_servidor_seg: float = 0.0
var _hora_servidor_sincronizada: bool = false

var _http_tiempo: HTTPRequest = null
var _sincronizando_tiempo: bool = false

# Nodos vigilados: instance_id -> { "node": Node3D, "last_pos": Vector3, "last_msec": int }
var _nodos_vigilados: Dictionary = {}
var _teleport_autorizado_hasta_msec: int = 0


func _ready() -> void:
	_ultimo_ticks_msec = Time.get_ticks_msec()
	_ultimo_unix_sistema = Time.get_unix_time_from_system()

	_http_tiempo = HTTPRequest.new()
	_http_tiempo.name = "ACHttpTime"
	_http_tiempo.timeout = AntiCheatConfig.TIMEOUT_SONDEO_HTTP_SEG
	add_child(_http_tiempo)
	_http_tiempo.request_completed.connect(_on_time_probe_done)


# ── Anti-Speedhack & Reloj del Sistema ────────────────────────────────────────

func verificar_tiempo_y_speedhack() -> Dictionary:
	var ahora_ticks := Time.get_ticks_msec()
	var ahora_unix := Time.get_unix_time_from_system()

	var dt_monotono := float(ahora_ticks - _ultimo_ticks_msec) / 1000.0
	var dt_sistema := ahora_unix - _ultimo_unix_sistema

	_ultimo_ticks_msec = ahora_ticks
	_ultimo_unix_sistema = ahora_unix

	# 1. Alteracion de Engine.time_scale
	if absf(Engine.time_scale - AntiCheatConfig.TIME_SCALE_ESPERADO) > AntiCheatConfig.TOLERANCIA_TIME_SCALE:
		var msg_ts := "Engine.time_scale alterado: %.3f" % Engine.time_scale
		anomalia_tiempo_detectada.emit("time_scale_tamper", msg_ts)
		return {"ok": false, "tipo": "time_scale_tamper", "detalle": msg_ts}

	# 2. Salto brusco en el reloj del sistema (p.ej. adelantar fecha para Pase Elite)
	if dt_monotono > 0.2 and absf(dt_sistema - dt_monotono) > AntiCheatConfig.DERIVA_MAX_RELOJ_SEG:
		var msg_clk := "Deriva de reloj del sistema (dt_sys=%.2fs vs dt_mono=%.2fs)" % [dt_sistema, dt_monotono]
		anomalia_tiempo_detectada.emit("clock_tamper", msg_clk)
		return {"ok": false, "tipo": "clock_tamper", "detalle": msg_clk}

	# 3. Desfase contra hora UTC del servidor (si ya se sincronizo)
	if _hora_servidor_sincronizada:
		if absf(_desfase_servidor_seg) > AntiCheatConfig.DESFASE_MAX_SERVIDOR_SEG:
			var msg_srv := "Reloj local desfasado %.0fs respecto al servidor" % _desfase_servidor_seg
			anomalia_tiempo_detectada.emit("server_clock_mismatch", msg_srv)
			return {"ok": false, "tipo": "server_clock_mismatch", "detalle": msg_srv}

	return {"ok": true, "tipo": "", "detalle": ""}


func sincronizar_hora_servidor() -> void:
	if _sincronizando_tiempo:
		return
	_sincronizando_tiempo = true
	var err := _http_tiempo.request(AntiCheatConfig.URL_SONDEO_INTERNET, [], HTTPClient.METHOD_HEAD)
	if err != OK:
		_sincronizando_tiempo = false


func _on_time_probe_done(result: int, _response_code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	_sincronizando_tiempo = false
	if result != HTTPRequest.RESULT_SUCCESS:
		return

	for h in headers:
		if h.to_lower().begins_with("date:"):
			var fecha_str := h.substr(5).strip_edges()
			var unix_srv := _parsear_http_date_rfc1123(fecha_str)
			if unix_srv > 0:
				_desfase_servidor_seg = Time.get_unix_time_from_system() - float(unix_srv)
				_hora_servidor_sincronizada = true
			break


func obtener_tiempo_unix_confiable() -> int:
	if _hora_servidor_sincronizada:
		return int(Time.get_unix_time_from_system() - _desfase_servidor_seg)
	return int(Time.get_unix_time_from_system())


func _parsear_http_date_rfc1123(rfc: String) -> int:
	# Formato tipico: "Mon, 14 Dec 2026 05:10:00 GMT"
	var partes := rfc.replace(",", "").split(" ", false)
	if partes.size() < 5:
		return 0
	var meses := {
		"Jan": 1, "Feb": 2, "Mar": 3, "Apr": 4, "May": 5, "Jun": 6,
		"Jul": 7, "Aug": 8, "Sep": 9, "Oct": 10, "Nov": 11, "Dec": 12,
	}
	var dia := int(partes[1])
	var mes := int(meses.get(partes[2], 0))
	var anio := int(partes[3])
	var hms := partes[4].split(":")
	if mes == 0 or hms.size() != 3:
		return 0
	var dict := {
		"year": anio,
		"month": mes,
		"day": dia,
		"hour": int(hms[0]),
		"minute": int(hms[1]),
		"second": int(hms[2]),
	}
	return Time.get_unix_time_from_datetime_dict(dict)


# ── Anti-Teleport / Anti-Speedhack fisico ─────────────────────────────────────

func registrar_entidad_vigilada(nodo: Node3D) -> void:
	if not is_instance_valid(nodo):
		return
	var id := nodo.get_instance_id()
	_nodos_vigilados[id] = {
		"node": nodo,
		"last_pos": nodo.global_position,
		"last_msec": Time.get_ticks_msec(),
	}


func desregistrar_entidad_vigilada(nodo: Node3D) -> void:
	if is_instance_valid(nodo):
		_nodos_vigilados.erase(nodo.get_instance_id())


func autorizar_teletransporte(duracion_seg: float = 2.0) -> void:
	_teleport_autorizado_hasta_msec = maxi(
		_teleport_autorizado_hasta_msec,
		Time.get_ticks_msec() + int(duracion_seg * 1000.0)
	)
	for id in _nodos_vigilados.keys():
		var info: Dictionary = _nodos_vigilados[id]
		var n: Node3D = info.get("node")
		if is_instance_valid(n):
			info["last_pos"] = n.global_position
			info["last_msec"] = Time.get_ticks_msec()


func verificar_entidades_fisicas() -> void:
	var ahora := Time.get_ticks_msec()
	var en_ventana_tp := ahora <= _teleport_autorizado_hasta_msec

	for id in _nodos_vigilados.keys().duplicate():
		var info: Dictionary = _nodos_vigilados[id]
		var n: Node3D = info.get("node")
		if not is_instance_valid(n):
			_nodos_vigilados.erase(id)
			continue

		var pos_actual := n.global_position
		var dt := float(ahora - int(info.get("last_msec", ahora))) / 1000.0
		if dt <= 0.05:
			continue

		var pos_anterior: Vector3 = info.get("last_pos", pos_actual)
		# Ignorar eje Y para no dar falsos positivos en caidas libres largas
		var dist_horizontal := Vector2(pos_actual.x - pos_anterior.x, pos_actual.z - pos_anterior.z).length()
		var velocidad_mps := dist_horizontal / dt

		info["last_pos"] = pos_actual
		info["last_msec"] = ahora

		if en_ventana_tp:
			continue

		if dist_horizontal >= AntiCheatConfig.DISTANCIA_TELEPORT_MIN_M or velocidad_mps > AntiCheatConfig.VELOCIDAD_MAX_VEHICULO_MPS:
			anomalia_movimiento_detectada.emit(n.name, velocidad_mps, dist_horizontal)
