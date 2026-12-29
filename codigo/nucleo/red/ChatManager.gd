extends Node

## ChatManager.gd — Cliente ligero de Chat Global y Privado (WebSocket bajo demanda, 0 BD para mensajes)
## Usa un Timer de 0.15s únicamente mientras el socket está activo para no consumir CPU por frame.

signal estado_chat_cambiado(conectado: bool)
signal mensaje_global_recibido(msg: Dictionary)
signal historial_global_cargado(mensajes: Array)
signal mensaje_sala_recibido(msg: Dictionary)
signal historial_sala_cargado(mensajes: Array)
signal mensaje_privado_recibido(peer_id: String, msg: Dictionary)
signal error_chat(mensaje: String)
signal presencia_ws_actualizada()
signal solicitud_amistad_en_vivo(from_id: String, from_name: String)

const DEFAULT_WS_URL := "wss://panterstudio.lat/nt-ws"
const MAX_HISTORIAL_MEMORIA := 40
const RECONNECT_INTERVAL_SEC := 8.0

var _ws: WebSocketPeer = null
var _poll_timer: Timer = null
var _conectado_ws: bool = false
var _autenticado_chat: bool = false
var _cierre_manual: bool = false
var _ultimo_intento_unix: float = 0.0
var _last_auth_id: String = ""
var _cola_envio: Array[Dictionary] = []
var _guest_id_cache: String = ""
var _reconnect_timer: Timer = null

var mensajes_globales: Array[Dictionary] = []
var mensajes_sala: Array[Dictionary] = []
var mensajes_privados: Dictionary = {} # peer_id -> Array[Dictionary]
var no_leidos_privados: Dictionary = {} # peer_id -> int
var no_leidos_sala: int = 0
var usuarios_conectados_ws: Dictionary = {} # user_id -> true
var _sala_actual_code: String = ""
var _ids_sala_vistos: Dictionary = {} # msg_id -> true

var amigos_cache: Array = []
var solicitudes_recibidas_cache: Array = []
var solicitudes_enviadas_cache: Array = []


func _ready() -> void:
	set_process(false)
	_poll_timer = Timer.new()
	_poll_timer.wait_time = 0.15
	_poll_timer.one_shot = false
	_poll_timer.timeout.connect(_on_poll_timeout)
	add_child(_poll_timer)

	_reconnect_timer = Timer.new()
	_reconnect_timer.wait_time = RECONNECT_INTERVAL_SEC
	_reconnect_timer.one_shot = true
	_reconnect_timer.timeout.connect(func() -> void:
		if not _cierre_manual and not esta_conectado():
			conectar_chat(true)
	)
	add_child(_reconnect_timer)

	var sb := get_node_or_null("/root/SupabaseManager")
	if sb:
		if sb.has_signal("amigos_actualizados") and not sb.amigos_actualizados.is_connected(_on_amigos_actualizados):
			sb.amigos_actualizados.connect(_on_amigos_actualizados)
		if sb.has_signal("auth_exito") and not sb.auth_exito.is_connected(_on_auth_exito):
			sb.auth_exito.connect(_on_auth_exito)

	# Si la sesion ya existe al arrancar, conectar automaticamente para presencia y chat privado
	if not ("--server" in OS.get_cmdline_args()):
		call_deferred("_intentar_autoconexion_inicial")


func _intentar_autoconexion_inicial() -> void:
	var sb := get_node_or_null("/root/SupabaseManager")
	var du := get_node_or_null("/root/DatosUsuario")
	var tiene_sesion := (sb and not str(sb.user_id).strip_edges().is_empty()) or (du and not str(du.id_usuario).strip_edges().is_empty())
	if tiene_sesion:
		conectar_chat()
		if sb and sb.has_method("obtener_amigos_y_solicitudes") and sb.has_method("esta_autenticado") and sb.esta_autenticado():
			sb.obtener_amigos_y_solicitudes()


func _on_auth_exito(_usuario: Dictionary) -> void:
	conectar_chat()
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("obtener_amigos_y_solicitudes"):
		sb.obtener_amigos_y_solicitudes()


func _on_amigos_actualizados(amigos: Array, recibidas: Array, enviadas: Array, ok: bool) -> void:
	if not ok:
		return
	amigos_cache = amigos
	solicitudes_recibidas_cache = recibidas
	solicitudes_enviadas_cache = enviadas


func obtener_mi_id() -> String:
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and not str(sb.user_id).strip_edges().is_empty():
		return str(sb.user_id).strip_edges()
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		if not str(du.firebase_uid).strip_edges().is_empty():
			return str(du.firebase_uid).strip_edges()
		if not str(du.id_usuario).strip_edges().is_empty():
			return str(du.id_usuario).strip_edges()
	if _guest_id_cache.is_empty():
		var cfg := ConfigFile.new()
		if cfg.load("user://chat_guest.cfg") == OK:
			_guest_id_cache = str(cfg.get_value("chat", "guest_id", "")).strip_edges()
		if _guest_id_cache.is_empty():
			_guest_id_cache = "guest_%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000]
			cfg.set_value("chat", "guest_id", _guest_id_cache)
			cfg.save("user://chat_guest.cfg")
	return _guest_id_cache


func obtener_mi_nombre() -> String:
	var du := get_node_or_null("/root/DatosUsuario")
	if du and not str(du.nombre_usuario).strip_edges().is_empty():
		return str(du.nombre_usuario).strip_edges()
	return "Conductor"


func esta_conectado() -> bool:
	return _autenticado_chat and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN


func esta_usuario_online(uid: String) -> bool:
	if uid.is_empty():
		return false
	if uid == obtener_mi_id():
		return true
	return usuarios_conectados_ws.has(uid)


func total_no_leidos() -> int:
	var total := 0
	for k in no_leidos_privados.keys():
		total += int(no_leidos_privados[k])
	return total


func marcar_leido(peer_id: String) -> void:
	if no_leidos_privados.has(peer_id):
		no_leidos_privados.erase(peer_id)


func marcar_sala_leida() -> void:
	no_leidos_sala = 0


func obtener_codigo_sala() -> String:
	var net := get_node_or_null("/root/Network")
	if net and "current_room_code" in net:
		return str(net.current_room_code).strip_edges().to_upper()
	return ""


func esta_en_sala() -> bool:
	if not obtener_codigo_sala().is_empty():
		return true
	var mm := get_tree().get_first_node_in_group("multiplayer_manager")
	return is_instance_valid(mm) and multiplayer and multiplayer.has_multiplayer_peer()


func _obtener_mi_peer_id() -> int:
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		return int(multiplayer.get_unique_id())
	return 0


func sincronizar_sala() -> void:
	var code := obtener_codigo_sala()
	if code != _sala_actual_code:
		_sala_actual_code = code
		mensajes_sala.clear()
		_ids_sala_vistos.clear()
		no_leidos_sala = 0
		historial_sala_cargado.emit(mensajes_sala)
	if esta_conectado():
		if not code.is_empty():
			_enviar_ws({
				"type": "chat_room_join",
				"room_code": code,
				"peer_id": _obtener_mi_peer_id()
			})
		else:
			_enviar_ws({"type": "chat_room_leave"})


func conectar_chat(forzar: bool = false) -> void:
	var mi_id := obtener_mi_id()
	if mi_id.is_empty():
		return
	_cierre_manual = false

	if _ws != null:
		var st := _ws.get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			if not _autenticado_chat or _last_auth_id != mi_id:
				_enviar_auth()
			return
		if st == WebSocketPeer.STATE_CONNECTING and not forzar:
			return

	var ahora := Time.get_unix_time_from_system()
	if not forzar and (ahora - _ultimo_intento_unix) < RECONNECT_INTERVAL_SEC:
		return
	_ultimo_intento_unix = ahora

	var url := DEFAULT_WS_URL
	var net := get_node_or_null("/root/Network")
	if net and "vps_signaling_url" in net and not str(net.vps_signaling_url).strip_edges().is_empty():
		url = str(net.vps_signaling_url).strip_edges()

	_ws = WebSocketPeer.new()
	_conectado_ws = false
	_autenticado_chat = false
	var err := _ws.connect_to_url(url)
	if err != OK:
		_ws = null
		estado_chat_cambiado.emit(false)
		_programar_reintento()
		return
	if _reconnect_timer and not _reconnect_timer.is_stopped():
		_reconnect_timer.stop()
	if _poll_timer and _poll_timer.is_stopped():
		_poll_timer.start()


func _programar_reintento() -> void:
	if _cierre_manual or _reconnect_timer == null:
		return
	if _reconnect_timer.is_stopped():
		_reconnect_timer.start(RECONNECT_INTERVAL_SEC)


func desconectar_chat() -> void:
	_cierre_manual = true
	if _reconnect_timer:
		_reconnect_timer.stop()
	if _poll_timer:
		_poll_timer.stop()
	if _ws != null:
		_ws.close()
		_ws = null
	_conectado_ws = false
	_autenticado_chat = false
	_last_auth_id = ""
	_cola_envio.clear()
	usuarios_conectados_ws.clear()
	estado_chat_cambiado.emit(false)


func enviar_global(texto: String) -> bool:
	var limpio := texto.strip_edges()
	if limpio.is_empty():
		return false
	if limpio.length() > 180:
		limpio = limpio.substr(0, 180)
	_enviar_o_encolar({
		"type": "chat_global_send",
		"text": limpio
	})
	return true


func enviar_sala(texto: String) -> bool:
	var limpio := texto.strip_edges()
	if limpio.is_empty():
		return false
	if not esta_en_sala():
		error_chat.emit("No estás dentro de ninguna sala.")
		return false
	if limpio.length() > 180:
		limpio = limpio.substr(0, 180)

	var code := obtener_codigo_sala()
	var mi_peer := _obtener_mi_peer_id()
	var msg_id := "%d-%d-%d" % [Time.get_unix_time_from_system(), mi_peer, randi() % 100000]
	var msg := {
		"id": msg_id,
		"room_code": code,
		"from_id": obtener_mi_id(),
		"from_name": obtener_mi_nombre(),
		"from_peer_id": mi_peer,
		"text": limpio,
		"ts": Time.get_unix_time_from_system() * 1000.0
	}

	# Entrega inmediata por RPC P2P (muestra burbuja encima del jugador en tiempo real)
	var mm := get_tree().get_first_node_in_group("multiplayer_manager")
	var enviado_rpc := false
	if is_instance_valid(mm) and mm.has_method("difundir_chat_sala") and multiplayer and multiplayer.has_multiplayer_peer():
		mm.difundir_chat_sala(msg)
		enviado_rpc = true

	# Además enviar a la VPS si está disponible para historial / lobby
	if not code.is_empty():
		var payload := {
			"type": "chat_room_send",
			"id": msg_id,
			"room_code": code,
			"from_peer_id": mi_peer,
			"text": limpio
		}
		if esta_conectado():
			_enviar_ws(payload)
		elif not enviado_rpc:
			_enviar_o_encolar(payload)

	if not enviado_rpc:
		_registrar_mensaje_sala(msg)
	return true


func recibir_mensaje_sala_rpc(msg: Dictionary) -> void:
	_registrar_mensaje_sala(msg)


func _registrar_mensaje_sala(msg: Dictionary) -> void:
	var mid := str(msg.get("id", ""))
	if not mid.is_empty():
		if _ids_sala_vistos.has(mid):
			return
		_ids_sala_vistos[mid] = true
		if _ids_sala_vistos.size() > MAX_HISTORIAL_MEMORIA * 3:
			_ids_sala_vistos.clear()
			_ids_sala_vistos[mid] = true
	mensajes_sala.append(msg)
	if mensajes_sala.size() > MAX_HISTORIAL_MEMORIA:
		mensajes_sala.pop_front()
	var mi_id := obtener_mi_id()
	if str(msg.get("from_id", "")) != mi_id:
		no_leidos_sala += 1
	mensaje_sala_recibido.emit(msg)


func enviar_privado(to_id: String, texto: String) -> bool:
	var destino := to_id.strip_edges()
	var limpio := texto.strip_edges()
	if destino.is_empty() or limpio.is_empty():
		return false
	if not esta_usuario_online(destino):
		error_chat.emit("Este jugador no está conectado en este momento.")
		return false
	if limpio.length() > 180:
		limpio = limpio.substr(0, 180)
	_enviar_o_encolar({
		"type": "chat_private_send",
		"to_id": destino,
		"text": limpio
	})
	return true


func notificar_solicitud_amistad(to_id: String) -> void:
	if to_id.strip_edges().is_empty():
		return
	if esta_conectado():
		_enviar_ws({
			"type": "friend_request_notify",
			"to_id": to_id.strip_edges(),
			"from_name": obtener_mi_nombre()
		})


func consultar_online() -> void:
	if esta_conectado():
		_enviar_ws({"type": "chat_online_query"})


func _enviar_o_encolar(payload: Dictionary) -> void:
	if esta_conectado():
		_enviar_ws(payload)
	else:
		_cola_envio.append(payload)
		if _cola_envio.size() > 10:
			_cola_envio.pop_front()
		conectar_chat(true)


func _enviar_ws(payload: Dictionary) -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(payload))


func _enviar_auth() -> void:
	var mi_id := obtener_mi_id()
	if mi_id.is_empty():
		return
	var du := get_node_or_null("/root/DatosUsuario")
	var sb := get_node_or_null("/root/SupabaseManager")
	var nivel := int(du.nivel) if du else 0
	var numero_id := int(du.id_publico_numero) if (du and "id_publico_numero" in du) else 0
	var discord := str(du.discord_username).strip_edges() if du else ""
	var provider := str(du.proveedor_auth).strip_edges() if (du and "proveedor_auth" in du) else ""
	var avatar_url := ""
	if sb and "user_metadata" in sb and sb.user_metadata is Dictionary:
		avatar_url = str(sb.user_metadata.get("avatar_url", sb.user_metadata.get("picture", ""))).strip_edges()

	_last_auth_id = mi_id
	_enviar_ws({
		"type": "chat_auth",
		"user_id": mi_id,
		"name": obtener_mi_nombre(),
		"numero_id": numero_id,
		"level": nivel,
		"discord": discord,
		"provider": provider,
		"avatar_url": avatar_url,
		"room_code": obtener_codigo_sala(),
		"peer_id": _obtener_mi_peer_id(),
		"status": "En linea"
	})


func _on_poll_timeout() -> void:
	if _ws == null:
		_poll_timer.stop()
		return

	_ws.poll()
	var state := _ws.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		if not _conectado_ws:
			_conectado_ws = true
			_enviar_auth()
			var t_auth := get_tree().create_timer(5.0)
			t_auth.timeout.connect(func() -> void:
				if not _autenticado_chat and _conectado_ws:
					error_chat.emit("El servidor VPS aún no responde al chat. Verifica server.js en la VPS.")
			)
		while _ws.get_available_packet_count() > 0:
			var raw := _ws.get_packet().get_string_from_utf8()
			_procesar_mensaje(raw)
	elif state == WebSocketPeer.STATE_CLOSED:
		_ws = null
		_conectado_ws = false
		_autenticado_chat = false
		_poll_timer.stop()
		usuarios_conectados_ws.clear()
		estado_chat_cambiado.emit(false)
		presencia_ws_actualizada.emit()
		error_chat.emit("No se pudo conectar al servidor de chat. Reintentando...")
		_programar_reintento()


func _procesar_mensaje(raw: String) -> void:
	var data = JSON.parse_string(raw)
	if not (data is Dictionary):
		return

	var tipo := str(data.get("type", ""))
	match tipo:
		"chat_ready":
			_autenticado_chat = true
			usuarios_conectados_ws.clear()
			var ids = data.get("online_ids", [])
			if ids is Array:
				for uid in ids:
					usuarios_conectados_ws[str(uid)] = true

			var hist = data.get("global_history", [])
			if hist is Array:
				mensajes_globales.clear()
				for m in hist:
					if m is Dictionary:
						mensajes_globales.append(m)
				if mensajes_globales.size() > MAX_HISTORIAL_MEMORIA:
					mensajes_globales = mensajes_globales.slice(mensajes_globales.size() - MAX_HISTORIAL_MEMORIA)
				historial_global_cargado.emit(mensajes_globales)

			for q in _cola_envio:
				_enviar_ws(q)
			_cola_envio.clear()

			sincronizar_sala()
			estado_chat_cambiado.emit(true)
			presencia_ws_actualizada.emit()

		"chat_room_ready":
			var hist_s = data.get("room_history", [])
			if hist_s is Array:
				for m in hist_s:
					if m is Dictionary:
						var mid := str(m.get("id", ""))
						if not mid.is_empty() and _ids_sala_vistos.has(mid):
							continue
						if not mid.is_empty():
							_ids_sala_vistos[mid] = true
						mensajes_sala.append(m)
				if mensajes_sala.size() > MAX_HISTORIAL_MEMORIA:
					mensajes_sala = mensajes_sala.slice(mensajes_sala.size() - MAX_HISTORIAL_MEMORIA)
				historial_sala_cargado.emit(mensajes_sala)

		"chat_room_msg":
			var msg_s = data.get("message", {})
			if msg_s is Dictionary:
				_registrar_mensaje_sala(msg_s)
				var p_id := int(msg_s.get("from_peer_id", 0))
				if p_id > 0:
					var mm := get_tree().get_first_node_in_group("multiplayer_manager")
					if is_instance_valid(mm) and mm.has_method("mostrar_burbuja_chat_3d"):
						mm.mostrar_burbuja_chat_3d(p_id, str(msg_s.get("from_name", "Conductor")), str(msg_s.get("text", "")))

		"chat_global_msg":
			var msg = data.get("message", {})
			if msg is Dictionary:
				mensajes_globales.append(msg)
				if mensajes_globales.size() > MAX_HISTORIAL_MEMORIA:
					mensajes_globales.pop_front()
				mensaje_global_recibido.emit(msg)

		"chat_private_msg":
			var msg = data.get("message", {})
			if msg is Dictionary:
				var mi_id := obtener_mi_id()
				var from_id := str(msg.get("from_id", ""))
				var to_id := str(msg.get("to_id", ""))
				var peer_id := to_id if from_id == mi_id else from_id
				if peer_id.is_empty():
					return
				if not mensajes_privados.has(peer_id):
					mensajes_privados[peer_id] = []
				var arr: Array = mensajes_privados[peer_id]
				arr.append(msg)
				if arr.size() > MAX_HISTORIAL_MEMORIA:
					arr.pop_front()
				if from_id != mi_id:
					no_leidos_privados[peer_id] = int(no_leidos_privados.get(peer_id, 0)) + 1
				mensaje_privado_recibido.emit(peer_id, msg)

		"chat_user_online":
			var uid := str(data.get("user_id", ""))
			if not uid.is_empty():
				usuarios_conectados_ws[uid] = true
				presencia_ws_actualizada.emit()

		"chat_user_offline":
			var uid := str(data.get("user_id", ""))
			if not uid.is_empty():
				usuarios_conectados_ws.erase(uid)
				presencia_ws_actualizada.emit()

		"chat_online_list":
			usuarios_conectados_ws.clear()
			var ids = data.get("online_ids", [])
			if ids is Array:
				for uid in ids:
					usuarios_conectados_ws[str(uid)] = true
			presencia_ws_actualizada.emit()

		"chat_private_error", "chat_rate_limited", "chat_error":
			var err_msg := str(data.get("message", "Error de chat."))
			error_chat.emit(err_msg)
			if tipo == "chat_private_error":
				var to_id := str(data.get("to_id", ""))
				if not to_id.is_empty():
					usuarios_conectados_ws.erase(to_id)
					presencia_ws_actualizada.emit()

		"friend_request_received":
			var from_id := str(data.get("from_id", ""))
			var from_name := str(data.get("from_name", "Conductor"))
			solicitud_amistad_en_vivo.emit(from_id, from_name)
			var sb := get_node_or_null("/root/SupabaseManager")
			if sb and sb.has_method("obtener_amigos_y_solicitudes"):
				sb.obtener_amigos_y_solicitudes()
