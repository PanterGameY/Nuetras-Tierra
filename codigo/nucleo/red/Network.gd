extends Node

# ═══════════════════════════════════════════════════════════════════════
# Network.gd — Singleton de Conectividad WebRTC Peer-to-Peer (Señalización WS)
# Soporta:
#   1. Señalización vía WebSocket (VPS / Servidor Node.js) para crear y listar salas.
#   2. Conexión directa Peer-to-Peer (WebRTCMultiplayerPeer) entre jugadores
#      sin depender de LAN ni abrir puertos en el router.
#   3. Tope de hasta 5 jugadores por sala (1 Host + 4 Clientes).
# ═══════════════════════════════════════════════════════════════════════

signal sala_creada_exito(info_sala: Dictionary)
signal conectado_a_sala(info_sala: Dictionary)
signal error_red(mensaje: String)
signal lista_jugadores_actualizada(nombres: Dictionary)
signal salas_lan_actualizadas(salas: Array)
signal partida_iniciada(escena_destino: String)
signal estado_senalizacion_cambiado(conectado: bool, mensaje: String)

enum ModoRed {
	HOST_JUGADOR_LAN,    # Compatibilidad legado
	VPS_SENALIZACION,    # WebRTC P2P con servidor de señalización WebSocket
	VPS_DEDICADO_24_7    # Reservado
}

const MAX_JUGADORES_SALA: int = 10
const DEFAULT_PORT: int = 10567
const DEDICATED_MAPA_DEFECTO: String = "res://mundo/editor_mapas/mapas_defecto/ciudad_prueba_grande.ntmap"
const DEDICATED_MAPA_NOMBRE: String = "Ciudad Prueba Grande"
const MULTIJUGADOR_SCENE: String = "res://mundo/principal/PrincipalMultijugador.tscn"
const CARGADOR_MAPAS_SCENE: String = "res://mundo/cargador_mapas/CargadorMapas.tscn"
const EDITOR_MAPAS_SCENE: String = CARGADOR_MAPAS_SCENE
const ICE_SERVERS := [
	{
		"urls": [
			"stun:stun.l.google.com:19302",
			"stun:stun1.l.google.com:19302",
			"stun:stun2.l.google.com:19302",
			"stun:stun3.l.google.com:19302",
			"stun:stun.cloudflare.com:3478",
			"stun:stun.stunprotocol.org:3478"
		]
	},
	{
		"urls": [
			"turn:openrelay.metered.ca:80",
			"turn:openrelay.metered.ca:443",
			"turn:openrelay.metered.ca:443?transport=tcp"
		],
		"username": "openrelayproject",
		"credential": "openrelayproject"
	}
]

var vps_ip: String = "85.239.244.153"
var vps_signaling_url: String = "ws://85.239.244.153:8080"
var modo_actual: ModoRed = ModoRed.VPS_SENALIZACION

var webrtc_peer: WebRTCMultiplayerPeer = null
var _ws: WebSocketPeer = null
var _ws_conectado: bool = false
var _peers_rtc: Dictionary = {} # peer_id (int) -> WebRTCPeerConnection
var _remote_desc_set: Dictionary = {} # peer_id (int) -> bool
var _pending_candidates: Dictionary = {} # peer_id (int) -> Array[Dictionary]
var _rtc_connect_timers: Dictionary = {} # peer_id (int) -> float
var _rtc_retries: Dictionary = {} # peer_id (int) -> int
var _rtc_offerer: Dictionary = {} # peer_id (int) -> bool
const RTC_CONNECT_TIMEOUT: float = 8.0
const RTC_MAX_RETRIES: int = 2
var _cola_mensajes_ws: Array[Dictionary] = []
var _list_poll_timer: float = 0.0
var _ws_reintentos: int = 0
var _ws_retry_timer: float = 0.0
var _enet_conectando: bool = false
var _enet_connect_timer: float = 0.0
const ENET_CONNECT_TIMEOUT: float = 8.0

var is_host: bool = false
var is_dedicated_vps: bool = false
var current_room_code: String = ""
var current_room_name: String = ""
var current_map_name: String = ""
var current_map_id: String = ""
var current_map_path: String = ""
var current_port: int = DEFAULT_PORT
var max_players_actual: int = MAX_JUGADORES_SALA
var partida_en_curso: bool = false

# Diccionario sincronizado de jugadores: peer_id (int) -> nombre (String)
var nombres_jugadores: Dictionary = {}

func _ready() -> void:
	if OS.has_environment("NT_VPS_IP") and OS.get_environment("NT_VPS_IP") != "":
		vps_ip = OS.get_environment("NT_VPS_IP")
	if OS.has_environment("NT_SIGNALING_URL") and OS.get_environment("NT_SIGNALING_URL") != "":
		vps_signaling_url = OS.get_environment("NT_SIGNALING_URL")

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_check_dedicated_cmdline()
	_iniciar_presencia_global()
	_iniciar_notificaciones_globales()

var _http_presence: HTTPRequest = null
var _presence_timer: Timer = null

func _iniciar_presencia_global() -> void:
	if is_dedicated_vps or ("--server" in OS.get_cmdline_args()):
		return
	_http_presence = HTTPRequest.new()
	_http_presence.name = "PresenceHTTP"
	_http_presence.request_completed.connect(_on_presence_completed)
	add_child(_http_presence)

	_presence_timer = Timer.new()
	_presence_timer.wait_time = 20.0
	_presence_timer.autostart = true
	_presence_timer.timeout.connect(_enviar_presencia_global)
	add_child(_presence_timer)
	get_tree().create_timer(2.0).timeout.connect(_enviar_presencia_global)

func _enviar_presencia_global() -> void:
	if _http_presence == null or _http_presence.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var du = get_node_or_null("/root/DatosUsuario")
	var uid := ""
	var pname := "Conductor"
	var lvl := 0
	var disc := ""
	var prov := ""
	if du:
		uid = str(du.get("id_usuario") if du.get("id_usuario") else "")
		if not str(du.get("nombre_usuario") if du.get("nombre_usuario") else "").strip_edges().is_empty():
			pname = str(du.get("nombre_usuario")).strip_edges()
		lvl = int(du.get("nivel") if du.get("nivel") != null else 0)
		disc = str(du.get("discord_username") if du.get("discord_username") else "")
		prov = str(du.get("proveedor_auth") if du.get("proveedor_auth") else "")
	if uid.is_empty():
		uid = OS.get_unique_id()

	var estado := "En menú"
	if not current_room_code.is_empty():
		estado = "En sala " + current_room_code
	elif partida_en_curso:
		estado = "En ruta (Solo)"

	var base := vps_signaling_url.replace("wss://", "https://").replace("ws://", "http://")
	var payload := JSON.stringify({
		"id": uid,
		"name": pname,
		"level": lvl,
		"discord": disc,
		"provider": prov,
		"status": estado,
	})
	_http_presence.request(base + "/presence", ["Content-Type: application/json"], HTTPClient.METHOD_POST, payload)

var _mod_overlay: CanvasLayer = null

func _on_presence_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code != 200 or body.is_empty():
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var ban_info = parsed.get("ban", null)
	if ban_info is Dictionary and not ban_info.is_empty():
		var reason := str(ban_info.get("reason", "Cuenta suspendida."))
		var exp = ban_info.get("expires_at", null)
		var tiempo := "Permanente"
		if exp != null and float(exp) > 0:
			var rem_min := int(max(1.0, (float(exp) - Time.get_unix_time_from_system() * 1000.0) / 60000.0))
			tiempo = "%d min restantes" % rem_min if rem_min < 120 else "%.1f horas restantes" % (rem_min / 60.0)
		_mostrar_overlay_moderacion("⛔ CUENTA SUSPENDIDA", "%s\n\nDuración: %s" % [reason, tiempo], true)
		return

	var actions = parsed.get("actions", [])
	if actions is Array:
		for act in actions:
			if not (act is Dictionary):
				continue
			var t := str(act.get("type", "warn"))
			var msg := str(act.get("message", ""))
			if t == "kick":
				if has_method("cerrar_conexion"):
					call("cerrar_conexion")
				_mostrar_overlay_moderacion("🚪 EXPULSADO DE LA SESIÓN", msg, false)
			else:
				_mostrar_overlay_moderacion("⚠️ ADVERTENCIA DEL STAFF", msg, false)

func _mostrar_overlay_moderacion(titulo: String, cuerpo: String, es_ban: bool) -> void:
	if is_instance_valid(_mod_overlay):
		_mod_overlay.queue_free()
	var layer := CanvasLayer.new()
	layer.layer = 120
	_mod_overlay = layer

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.05, 0.85)
	layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 260)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.95)
	sb.border_color = Color(0.78, 0.28, 0.26, 0.95) if es_ban else Color(0.88, 0.68, 0.28, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var lbl_t := Label.new()
	lbl_t.text = titulo
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.add_theme_font_size_override("font_size", 28)
	lbl_t.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 1.0) if not es_ban else Color(0.95, 0.35, 0.32, 1.0))
	vbox.add_child(lbl_t)

	var lbl_b := Label.new()
	lbl_b.text = cuerpo
	lbl_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_b.add_theme_font_size_override("font_size", 20)
	vbox.add_child(lbl_b)

	var btn := Button.new()
	btn.text = "Salir del Juego" if es_ban else "Entendido"
	btn.custom_minimum_size = Vector2(200, 48)
	btn.pressed.connect(func():
		if es_ban:
			get_tree().quit()
		elif is_instance_valid(layer):
			layer.queue_free()
	)
	vbox.add_child(btn)
	get_tree().root.add_child(layer)

var _http_notif: HTTPRequest = null
var _http_notif_img: HTTPRequest = null
var _notif_overlay: CanvasLayer = null
var _notif_pending: Dictionary = {}

func _iniciar_notificaciones_globales() -> void:
	if is_dedicated_vps or ("--server" in OS.get_cmdline_args()):
		return
	_http_notif = HTTPRequest.new()
	_http_notif.name = "GlobalNotifHTTP"
	_http_notif.request_completed.connect(_on_global_notif_completed)
	add_child(_http_notif)
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_instance_valid(_http_notif):
			_http_notif.request("http://%s:8080/notifications/active" % vps_ip)
	)

func _notif_ya_vista(id: String) -> bool:
	if id.is_empty():
		return false
	var cfg := ConfigFile.new()
	if cfg.load("user://notif_seen.cfg") != OK:
		return false
	var seen: Array = cfg.get_value("notifs", "seen", [])
	return id in seen

func _marcar_notif_vista(id: String) -> void:
	if id.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.load("user://notif_seen.cfg")
	var seen: Array = cfg.get_value("notifs", "seen", [])
	if not (id in seen):
		seen.append(id)
	if seen.size() > 50:
		seen = seen.slice(seen.size() - 50)
	cfg.set_value("notifs", "seen", seen)
	cfg.save("user://notif_seen.cfg")

func _on_global_notif_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code != 200 or body.is_empty():
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.get("ok", false):
		return
	var list: Array = parsed.get("notifications", [])
	for item in list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		if not bool(item.get("active", true)):
			continue
		if not bool(item.get("show_on_game", true)):
			continue
		var nid := str(item.get("id", ""))
		if _notif_ya_vista(nid):
			continue
		_notif_pending = item
		var img_url := str(item.get("image_url", "")).strip_edges()
		if img_url.begins_with("http"):
			_http_notif_img = HTTPRequest.new()
			_http_notif_img.name = "GlobalNotifImgHTTP"
			_http_notif_img.request_completed.connect(_on_global_notif_img_completed)
			add_child(_http_notif_img)
			_http_notif_img.request(img_url)
		else:
			_mostrar_overlay_notificacion(_notif_pending, null)
		break

func _on_global_notif_img_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var tex: Texture2D = null
	if response_code == 200 and not body.is_empty():
		var img := Image.new()
		if img.load_png_from_buffer(body) == OK or img.load_jpg_from_buffer(body) == OK or img.load_webp_from_buffer(body) == OK:
			tex = ImageTexture.create_from_image(img)
	if is_instance_valid(_http_notif_img):
		_http_notif_img.queue_free()
		_http_notif_img = null
	_mostrar_overlay_notificacion(_notif_pending, tex)

func _reproducir_sonido_notificacion() -> void:
	var sample_rate := 22050
	var duration := 0.55
	var num_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(num_samples * 2)
	var freqs := [523.25, 659.25, 783.99]
	for i in range(num_samples):
		var t := float(i) / float(sample_rate)
		var val := 0.0
		for idx in range(freqs.size()):
			var start_t := idx * 0.11
			if t >= start_t:
				var local_t := t - start_t
				var env := exp(-local_t * 7.5) * minf(1.0, local_t / 0.015)
				val += sin(TAU * freqs[idx] * local_t) * env * 0.25
		var s := clampi(int(val * 32767.0), -32767, 32767)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	var player := AudioStreamPlayer.new()
	player.stream = wav
	player.volume_db = -4.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _mostrar_overlay_notificacion(notif: Dictionary, tex: Texture2D) -> void:
	if is_instance_valid(_notif_overlay):
		_notif_overlay.queue_free()
	var nid := str(notif.get("id", ""))
	var layer := CanvasLayer.new()
	layer.layer = 115
	_notif_overlay = layer

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.04, 0.05, 0.84)
	layer.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 420)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.95)
	sb.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 6
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var badge_lbl := Label.new()
	badge_lbl.text = "  %s  " % str(notif.get("badge", "COMUNICADO OFICIAL")).to_upper()
	badge_lbl.add_theme_font_size_override("font_size", 16)
	badge_lbl.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color(0.88, 0.68, 0.28, 0.16)
	badge_sb.border_color = Color(0.88, 0.68, 0.28, 0.65)
	badge_sb.set_border_width_all(1)
	badge_sb.set_corner_radius_all(8)
	badge_sb.set_content_margin_all(6)
	badge_lbl.add_theme_stylebox_override("normal", badge_sb)
	header.add_child(badge_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(44, 40)
	var x_sb := StyleBoxFlat.new()
	x_sb.bg_color = Color(0.78, 0.28, 0.26, 0.22)
	x_sb.border_color = Color(0.78, 0.28, 0.26, 0.95)
	x_sb.set_border_width_all(1)
	x_sb.set_corner_radius_all(8)
	close_x.add_theme_stylebox_override("normal", x_sb)
	close_x.add_theme_font_size_override("font_size", 20)
	header.add_child(close_x)

	if tex != null:
		var img_rect := TextureRect.new()
		img_rect.texture = tex
		img_rect.custom_minimum_size = Vector2(700, 220)
		img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		vbox.add_child(img_rect)

	var lbl_t := Label.new()
	lbl_t.text = str(notif.get("title", "Anuncio de Nuestra Tierra 2.0"))
	lbl_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_t.add_theme_font_size_override("font_size", 32)
	lbl_t.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 1.0))
	vbox.add_child(lbl_t)

	var lbl_b := Label.new()
	lbl_b.text = str(notif.get("message", ""))
	lbl_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_b.add_theme_font_size_override("font_size", 22)
	lbl_b.add_theme_color_override("font_color", Color(0.78, 0.81, 0.85, 0.92))
	vbox.add_child(lbl_b)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(footer)

	var btn := Button.new()
	btn.text = "Entendido / Cerrar"
	btn.custom_minimum_size = Vector2(240, 50)
	var btn_sb := StyleBoxFlat.new()
	btn_sb.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	btn_sb.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", btn_sb)
	btn.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
	btn.add_theme_font_size_override("font_size", 22)
	footer.add_child(btn)

	var cerrar := func():
		_marcar_notif_vista(nid)
		if is_instance_valid(layer):
			layer.queue_free()

	close_x.pressed.connect(cerrar)
	btn.pressed.connect(cerrar)

	get_tree().root.add_child(layer)
	panel.pivot_offset = panel.custom_minimum_size * 0.5
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if bool(notif.get("play_sound", true)):
		_reproducir_sonido_notificacion()

func _check_dedicated_cmdline() -> void:
	var args := OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	if not ("--server" in args):
		return
	var port := DEFAULT_PORT
	var max_p := MAX_JUGADORES_SALA
	var map_name := DEDICATED_MAPA_NOMBRE
	var map_path := DEDICATED_MAPA_DEFECTO
	for i in range(args.size()):
		if args[i] == "--port" and i + 1 < args.size():
			port = int(args[i + 1])
		elif args[i] == "--max-players" and i + 1 < args.size():
			max_p = clampi(int(args[i + 1]), 2, MAX_JUGADORES_SALA)
		elif args[i] == "--map-name" and i + 1 < args.size():
			map_name = String(args[i + 1])
		elif args[i] == "--map-path" and i + 1 < args.size():
			map_path = String(args[i + 1])
	Engine.set_meta("nt_editor_mapa_ruta", map_path)
	Engine.set_meta("nt_editor_mapa_nombre", map_name)
	Engine.set_meta("nt_jugar_directo", true)
	Engine.set_meta("nt_mp_modo_activo", true)
	call_deferred("iniciar_servidor_dedicado_enet", port, max_p, map_name, map_path)

func iniciar_servidor_dedicado_enet(port: int = DEFAULT_PORT, max_players: int = MAX_JUGADORES_SALA, map_name: String = DEDICATED_MAPA_NOMBRE, map_path: String = DEDICATED_MAPA_DEFECTO) -> int:
	_limpiar_solo_webrtc()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(port, clampi(max_players, 2, MAX_JUGADORES_SALA))
	if err != OK:
		push_error("[Network/ENet] No se pudo iniciar servidor dedicado en puerto %d: %d" % [port, err])
		return err
	multiplayer.multiplayer_peer = enet
	is_host = true
	is_dedicated_vps = true
	partida_en_curso = true
	max_players_actual = clampi(max_players, 2, MAX_JUGADORES_SALA)
	current_room_code = "OFICIAL"
	current_room_name = "SALA OFICIAL 24/7 · CONVOY"
	current_map_name = map_name
	current_map_path = map_path
	current_map_id = _extraer_id_mapa_de_ruta(map_path)
	Engine.set_meta("nt_editor_mapa_ruta", map_path)
	Engine.set_meta("nt_editor_mapa_nombre", map_name)
	Engine.set_meta("nt_jugar_directo", true)
	Engine.set_meta("nt_mp_modo_activo", true)
	print("[Network/ENet] Servidor Dedicado 24/7 iniciado en puerto %d | Máx %d jugadores | Mapa: %s" % [port, max_players_actual, map_name])
	if not (get_tree().current_scene and get_tree().current_scene.scene_file_path == CARGADOR_MAPAS_SCENE):
		get_tree().change_scene_to_file(CARGADOR_MAPAS_SCENE)
	return OK

func unirse_servidor_dedicado_enet(host: String, port: int = DEFAULT_PORT, map_name: String = DEDICATED_MAPA_NOMBRE, map_path: String = DEDICATED_MAPA_DEFECTO) -> int:
	_limpiar_solo_webrtc()
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client(host.strip_edges(), port)
	if err != OK:
		error_red.emit("NO SE PUDO CONECTAR AL SERVIDOR DEDICADO (%d)." % err)
		return err
	multiplayer.multiplayer_peer = enet
	is_host = false
	is_dedicated_vps = true
	_enet_conectando = true
	_enet_connect_timer = ENET_CONNECT_TIMEOUT
	current_room_code = "OFICIAL"
	current_room_name = "SALA OFICIAL 24/7 · CONVOY"
	current_map_name = map_name
	current_map_path = map_path
	current_map_id = _extraer_id_mapa_de_ruta(map_path)
	return OK

func _process(delta: float) -> void:
	_procesar_precarga_secuencial(delta)
	if _enet_conectando:
		_enet_connect_timer -= delta
		if _enet_connect_timer <= 0.0:
			_enet_conectando = false
			cerrar_conexion()
			error_red.emit("SERVIDOR OFICIAL 24/7 NO DISPONIBLE (TIEMPO AGOTADO).")

	if _ws:
		_ws.poll()
		var state := _ws.get_ready_state()
		if state == WebSocketPeer.STATE_OPEN:
			if not _ws_conectado:
				_ws_conectado = true
				_ws_reintentos = 0
				_ws_retry_timer = 0.0
				estado_senalizacion_cambiado.emit(true, "CONECTADO AL SERVIDOR WEBRTC")
				_vaciar_cola_ws()

			while _ws.get_available_packet_count() > 0:
				var raw := _ws.get_packet().get_string_from_utf8()
				_procesar_mensaje_ws(raw)

			# Refresco periódico de salas mientras estamos en el lobby sin sala activa
			if current_room_code == "":
				_list_poll_timer += delta
				if _list_poll_timer >= 4.0:
					_list_poll_timer = 0.0
					_enviar_ws({"type": "list_rooms"})
		elif state == WebSocketPeer.STATE_CLOSED:
			var code := _ws.get_close_code()
			_ws = null
			if _ws_conectado:
				_ws_conectado = false
				estado_senalizacion_cambiado.emit(false, "DESCONECTADO DE SEÑALIZACIÓN (%d)" % code)
			elif _ws_reintentos < 12:
				_ws_reintentos += 1
				_ws_retry_timer = 4.0
				estado_senalizacion_cambiado.emit(false, "DESPERTANDO SERVIDOR WEBRTC (%d/12)..." % _ws_reintentos)
			else:
				_ws_reintentos = 0
				estado_senalizacion_cambiado.emit(false, "NO SE PUDO CONECTAR AL SERVIDOR WEBRTC")
				error_red.emit("NO SE PUDO CONECTAR AL SERVIDOR DE SEÑALIZACIÓN WEBRTC.")
	elif _ws_retry_timer > 0.0:
		_ws_retry_timer -= delta
		if _ws_retry_timer <= 0.0:
			conectar_senalizacion()

	if webrtc_peer:
		webrtc_peer.poll()
		_actualizar_timeouts_webrtc(delta)

# ─────────────────────────────────────────────────────────────────────────────
# SEÑALIZACIÓN WEBSOCKET
# ─────────────────────────────────────────────────────────────────────────────

func conectar_senalizacion(custom_url: String = "") -> int:
	if custom_url.strip_edges() != "":
		vps_signaling_url = custom_url.strip_edges()

	if _ws and (_ws.get_ready_state() == WebSocketPeer.STATE_OPEN or _ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING):
		return OK

	_ws = WebSocketPeer.new()
	var err := _ws.connect_to_url(vps_signaling_url)
	if err != OK:
		_ws = null
		_ws_conectado = false
		estado_senalizacion_cambiado.emit(false, "ERROR DE URL WEBSOCKET")
		error_red.emit("ERROR AL CONECTAR CON SEÑALIZACIÓN WEBRTC (%d)." % err)
		return err

	estado_senalizacion_cambiado.emit(false, "CONECTANDO A SERVIDOR WEBRTC...")
	return OK

func configurar_vps(nueva_ip_vps: String, nueva_url_senalizacion: String = "") -> void:
	if nueva_ip_vps.strip_edges() != "":
		vps_ip = nueva_ip_vps.strip_edges()
	if nueva_url_senalizacion.strip_edges() != "":
		vps_signaling_url = nueva_url_senalizacion.strip_edges()
		if _ws:
			_ws.close()
			_ws = null
			_ws_conectado = false
	var red = get_node_or_null("/root/RedManager")
	if red and red.has_method("configurar_endpoints_vps"):
		red.configurar_endpoints_vps(vps_ip, vps_signaling_url)

func solicitar_lista_salas() -> void:
	_enviar_ws({"type": "list_rooms"})

func _enviar_ws(payload: Dictionary) -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_ws.send_text(JSON.stringify(payload))
		return

	_cola_mensajes_ws.append(payload)
	conectar_senalizacion()

func _vaciar_cola_ws() -> void:
	if not _ws or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	for msg in _cola_mensajes_ws:
		_ws.send_text(JSON.stringify(msg))
	_cola_mensajes_ws.clear()

# ─────────────────────────────────────────────────────────────────────────────
# CREAR / UNIRSE A SALAS WEBRTC P2P
# ─────────────────────────────────────────────────────────────────────────────

func crear_sala_webrtc(room_name: String = "", max_players: int = MAX_JUGADORES_SALA, map_name: String = "Principal", map_path: String = "") -> int:
	_limpiar_solo_webrtc()
	max_players_actual = clampi(max_players, 2, MAX_JUGADORES_SALA)
	var nombre_host := _obtener_nombre_local()
	current_room_name = room_name.strip_edges() if room_name.strip_edges() != "" else ("CONVOY DE " + nombre_host.to_upper())
	current_map_name = map_name.strip_edges() if map_name.strip_edges() != "" else "Principal"
	current_map_path = map_path.strip_edges()
	current_map_id = _extraer_id_mapa_de_ruta(current_map_path)

	webrtc_peer = WebRTCMultiplayerPeer.new()
	var err := webrtc_peer.create_server()
	if err != OK:
		webrtc_peer = null
		error_red.emit("NO SE PUDO INICIAR HOST WEBRTC (CÓDIGO %d)." % err)
		return err

	multiplayer.multiplayer_peer = webrtc_peer
	is_host = true
	is_dedicated_vps = false

	_enviar_ws({
		"type": "create_room",
		"player_name": nombre_host,
		"room_name": current_room_name,
		"map_name": current_map_name,
		"map_id": current_map_id,
		"max_players": max_players_actual
	})
	return OK

func unirse_sala_webrtc(room_code: String) -> int:
	var code := room_code.strip_edges().to_upper()
	if code == "":
		error_red.emit("INGRESA UN CÓDIGO DE SALA VÁLIDO.")
		return ERR_INVALID_PARAMETER

	_limpiar_solo_webrtc()
	is_host = false
	current_room_code = code

	_enviar_ws({
		"type": "join_room",
		"code": code,
		"player_name": _obtener_nombre_local()
	})
	return OK

# Wrappers de compatibilidad con llamadas anteriores
func start_server_on_port(_port: int = DEFAULT_PORT, max_players: int = MAX_JUGADORES_SALA, room_name: String = "", _dedicated_headless: bool = false) -> int:
	return crear_sala_webrtc(room_name, max_players)

func start_server_for_room(_room_code: String, max_players: int = MAX_JUGADORES_SALA, room_name: String = "") -> int:
	return crear_sala_webrtc(room_name, max_players)

func start_client_for_host(room_code_or_ip: String, _port: int = DEFAULT_PORT) -> int:
	return unirse_sala_webrtc(room_code_or_ip)

func start_client_for_room(room_code: String, custom_ws_url: String = "") -> int:
	if custom_ws_url.strip_edges() != "":
		configurar_vps(vps_ip, custom_ws_url)
	return unirse_sala_webrtc(room_code)

func iniciar_escucha_lan() -> void:
	conectar_senalizacion()
	solicitar_lista_salas()

func detener_escucha_lan() -> void:
	pass

# ─────────────────────────────────────────────────────────────────────────────
# PROCESAMIENTO DE MENSAJES DE SEÑALIZACIÓN + NEGOCIACIÓN WEBRTC
# ─────────────────────────────────────────────────────────────────────────────

func _procesar_mensaje_ws(raw: String) -> void:
	var data = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return

	var msg_type := String(data.get("type", ""))
	match msg_type:
		"welcome":
			solicitar_lista_salas()

		"room_list":
			var salas: Array = data.get("rooms", [])
			salas_lan_actualizadas.emit(salas)

		"room_created":
			current_room_code = String(data.get("code", ""))
			var room_info: Dictionary = data.get("room", {})
			current_room_name = String(room_info.get("name", current_room_name))
			_aplicar_diccionario_jugadores(data.get("players", {}))
			if is_host and not is_dedicated_vps and not nombres_jugadores.has(1):
				nombres_jugadores[1] = _obtener_nombre_local()
				_sincronizar_con_red_manager()
				lista_jugadores_actualizada.emit(nombres_jugadores)
			var info := {
				"room_code": current_room_code,
				"room_name": current_room_name,
				"max_players": max_players_actual,
				"players": nombres_jugadores.size()
			}
			print("[Network/WebRTC] Sala creada: ", current_room_code)
			sala_creada_exito.emit(info)

		"room_joined":
			current_room_code = String(data.get("code", ""))
			var my_id := int(data.get("peer_id", 2))
			var room_info: Dictionary = data.get("room", {})
			current_room_name = String(room_info.get("name", "SALA P2P"))
			current_map_name = String(room_info.get("map_name", ""))
			current_map_id = String(room_info.get("map_id", ""))
			if current_map_id != "" and current_map_path == "":
				current_map_path = "user://mapas/com_%s.ntmap" % current_map_id
			max_players_actual = int(room_info.get("max_players", MAX_JUGADORES_SALA))

			webrtc_peer = WebRTCMultiplayerPeer.new()
			var err := webrtc_peer.create_client(my_id)
			if err != OK:
				webrtc_peer = null
				error_red.emit("NO SE PUDO CREAR CLIENTE WEBRTC (CÓDIGO %d)." % err)
				return

			multiplayer.multiplayer_peer = webrtc_peer
			_aplicar_diccionario_jugadores(data.get("players", {}))

			var existing: Array = data.get("existing_peers", [])
			for p in existing:
				var remote_id := int(p.get("peer_id", 0))
				if remote_id > 0 and remote_id != my_id:
					_crear_peer_rtc(remote_id, true)

			conectado_a_sala.emit({
				"peer_id": my_id,
				"room_code": current_room_code,
				"room_name": current_room_name
			})

		"peer_connected":
			var remote_id := int(data.get("peer_id", 0))
			var remote_name := String(data.get("name", "")).strip_edges()
			if remote_id > 0:
				if remote_name != "":
					nombres_jugadores[remote_id] = remote_name
					_sincronizar_con_red_manager()
					lista_jugadores_actualizada.emit(nombres_jugadores)
				_crear_peer_rtc(remote_id, false)

		"peer_disconnected":
			var remote_id := int(data.get("peer_id", 0))
			if _peers_rtc.has(remote_id):
				var pc: WebRTCPeerConnection = _peers_rtc[remote_id]
				if pc:
					pc.close()
				_peers_rtc.erase(remote_id)
			_remote_desc_set.erase(remote_id)
			_pending_candidates.erase(remote_id)
			_rtc_connect_timers.erase(remote_id)
			_rtc_retries.erase(remote_id)
			_rtc_offerer.erase(remote_id)
			if webrtc_peer and webrtc_peer.has_peer(remote_id):
				webrtc_peer.remove_peer(remote_id)
			if remote_id > 1 and nombres_jugadores.has(remote_id):
				nombres_jugadores.erase(remote_id)
				_sincronizar_con_red_manager()
				lista_jugadores_actualizada.emit(nombres_jugadores)

		"players_updated":
			_aplicar_diccionario_jugadores(data.get("players", {}))

		"offer", "answer":
			var from_id := int(data.get("from_id", 0))
			var sdp := String(data.get("sdp", ""))
			if from_id <= 0 or sdp == "":
				return
			var pc := _obtener_o_crear_peer_rtc(from_id)
			if pc:
				pc.set_remote_description(msg_type, sdp)
				_remote_desc_set[from_id] = true
				if _pending_candidates.has(from_id):
					for cand in _pending_candidates[from_id]:
						pc.add_ice_candidate(str(cand.get("media", "")), int(cand.get("index", 0)), str(cand.get("name", "")))
					_pending_candidates.erase(from_id)

		"candidate":
			var from_id := int(data.get("from_id", 0))
			var media := String(data.get("media", ""))
			var index := int(data.get("index", 0))
			var cand_name := String(data.get("name", ""))
			if from_id <= 0:
				return
			if not _remote_desc_set.get(from_id, false):
				if not _pending_candidates.has(from_id):
					_pending_candidates[from_id] = []
				_pending_candidates[from_id].append({"media": media, "index": index, "name": cand_name})
				return
			var pc := _obtener_o_crear_peer_rtc(from_id)
			if pc:
				pc.add_ice_candidate(media, index, cand_name)

		"game_started":
			var scene := String(data.get("scene", MULTIJUGADOR_SCENE))
			var m_name := String(data.get("map_name", current_map_name))
			var m_id := String(data.get("map_id", current_map_id))
			var m_path := String(data.get("map_path", current_map_path))
			if m_id != "" and m_path == "":
				m_path = "user://mapas/com_%s.ntmap" % m_id
			_cargar_escena_multijugador_local(scene, m_name, m_path)

		"room_closed":
			var reason := String(data.get("reason", "El anfitrión cerró la sala."))
			cerrar_conexion()
			error_red.emit(reason.to_upper())

		"error":
			var msg := String(data.get("message", "Error de señalización WebRTC"))
			error_red.emit(msg.to_upper())

func _obtener_o_crear_peer_rtc(remote_id: int) -> WebRTCPeerConnection:
	if _peers_rtc.has(remote_id):
		return _peers_rtc[remote_id]
	return _crear_peer_rtc(remote_id, false)

func _crear_peer_rtc(remote_id: int, enviar_oferta: bool) -> WebRTCPeerConnection:
	if not webrtc_peer:
		return null
	if _peers_rtc.has(remote_id):
		return _peers_rtc[remote_id]

	var pc := WebRTCPeerConnection.new()
	if pc == null:
		error_red.emit("FALTA LA EXTENSIÓN NATIVA DE WEBRTC (webrtc-native) EN EL PROYECTO.")
		return null

	var err := pc.initialize({"iceServers": ICE_SERVERS})
	if err != OK:
		error_red.emit("NO SE PUDO INICIALIZAR WEBRTC P2P (ERROR %d). VERIFICA webrtc-native." % err)
		return null

	pc.session_description_created.connect(_on_rtc_session_description.bind(remote_id, pc))
	pc.ice_candidate_created.connect(_on_rtc_ice_candidate.bind(remote_id))

	var add_err := webrtc_peer.add_peer(pc, remote_id)
	if add_err != OK:
		push_error("[Network/WebRTC] Error al registrar peer %d: %d" % [remote_id, add_err])
		return null

	_peers_rtc[remote_id] = pc
	_rtc_offerer[remote_id] = enviar_oferta
	_rtc_connect_timers[remote_id] = 0.0
	if enviar_oferta:
		pc.create_offer()
	return pc

func _actualizar_timeouts_webrtc(delta: float) -> void:
	for rid in _peers_rtc.keys().duplicate():
		var pc: WebRTCPeerConnection = _peers_rtc.get(rid, null)
		if not pc:
			continue
		var st := pc.get_connection_state()
		if st == WebRTCPeerConnection.STATE_CONNECTED:
			_rtc_connect_timers.erase(rid)
			_rtc_retries.erase(rid)
			continue
		var es_oferente := bool(_rtc_offerer.get(rid, false))
		if not es_oferente:
			continue
		var elapsed := float(_rtc_connect_timers.get(rid, 0.0)) + delta
		_rtc_connect_timers[rid] = elapsed
		if st == WebRTCPeerConnection.STATE_FAILED or elapsed >= RTC_CONNECT_TIMEOUT:
			var intentos := int(_rtc_retries.get(rid, 0))
			if intentos < RTC_MAX_RETRIES:
				_rtc_retries[rid] = intentos + 1
				print("[Network/WebRTC] Reintentando conexión P2P con peer %d (%d/%d)..." % [rid, intentos + 1, RTC_MAX_RETRIES])
				_reintentar_peer_rtc(int(rid))
			else:
				_rtc_connect_timers.erase(rid)

func _reintentar_peer_rtc(remote_id: int) -> void:
	if not webrtc_peer:
		return
	if _peers_rtc.has(remote_id):
		var old_pc: WebRTCPeerConnection = _peers_rtc[remote_id]
		if old_pc:
			old_pc.close()
		_peers_rtc.erase(remote_id)
	if webrtc_peer.has_peer(remote_id):
		webrtc_peer.remove_peer(remote_id)
	_remote_desc_set.erase(remote_id)
	_pending_candidates.erase(remote_id)
	_crear_peer_rtc(remote_id, true)

func _on_rtc_session_description(type: String, sdp: String, remote_id: int, pc: WebRTCPeerConnection) -> void:
	pc.set_local_description(type, sdp)
	_enviar_ws({
		"type": type,
		"target_id": remote_id,
		"sdp": sdp
	})

func _on_rtc_ice_candidate(media: String, index: int, cand_name: String, remote_id: int) -> void:
	_enviar_ws({
		"type": "candidate",
		"target_id": remote_id,
		"media": media,
		"index": index,
		"name": cand_name
	})

# ─────────────────────────────────────────────────────────────────────────────
# EVENTOS MULTIPLAYER Y SINCRONIZACIÓN DE JUGADORES
# ─────────────────────────────────────────────────────────────────────────────

func _on_peer_connected(id: int) -> void:
	print("[Network/WebRTC] Peer P2P conectado: ", id)
	# En el servidor dedicado 24/7 el cliente permanece primero en la Sala de Espera
	# (ve a los conectados y el botón JUGAR); la escena de juego se carga cuando él lo pulsa.
	if is_host and partida_en_curso and not is_dedicated_vps:
		var escena_actual := CARGADOR_MAPAS_SCENE if (current_map_path != "" or (current_map_name != "" and current_map_name.to_lower() != "principal")) else MULTIJUGADOR_SCENE
		_rpc_cargar_escena_multijugador.rpc_id(id, escena_actual, current_map_name, current_map_path)

func _on_peer_disconnected(id: int) -> void:
	print("[Network/WebRTC] Peer P2P desconectado: ", id)
	# Servidor dedicado 24/7: mantener sincronizada la lista de la Sala de Espera
	if is_host and is_dedicated_vps and id != 1 and nombres_jugadores.has(id):
		nombres_jugadores.erase(id)
		var pm_d = get_node_or_null("/root/PlayersManager")
		if pm_d and pm_d.has_method("eliminar_jugador"):
			pm_d.eliminar_jugador(id)
		_sincronizar_con_red_manager()
		if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
			_rpc_sincronizar_lista_jugadores.rpc(nombres_jugadores, current_room_name, max_players_actual)
		else:
			lista_jugadores_actualizada.emit(nombres_jugadores)
		return
	# En el lobby, el servidor de señalización (players_updated / peer_disconnected) es la fuente de verdad
	# para evitar que un fallo/reinicio temporal de WebRTC borre a los jugadores en la pantalla del Host.
	if partida_en_curso and id != 1 and nombres_jugadores.has(id):
		nombres_jugadores.erase(id)
		var pm = get_node_or_null("/root/PlayersManager")
		if pm and pm.has_method("eliminar_jugador"):
			pm.eliminar_jugador(id)
		_sincronizar_con_red_manager()
		lista_jugadores_actualizada.emit(nombres_jugadores)

func _on_connected_to_server() -> void:
	_enet_conectando = false
	var mi_id := multiplayer.get_unique_id()
	var mi_nombre := _obtener_nombre_local()
	print("[Network/WebRTC] Túnel P2P establecido con Host. Mi ID: ", mi_id)
	if is_dedicated_vps:
		# Conexión ENet al servidor oficial 24/7: entrar a la sección de espera
		if not nombres_jugadores.has(mi_id):
			nombres_jugadores[mi_id] = mi_nombre
		print("[Network/ENet] Conectado al servidor dedicado 24/7. Mi ID: ", mi_id)
		conectado_a_sala.emit({
			"peer_id": mi_id,
			"room_code": current_room_code,
			"room_name": current_room_name,
			"dedicated": true
		})
	_rpc_registrar_jugador_en_host.rpc_id(1, mi_id, mi_nombre)

func _on_connection_failed() -> void:
	var era_dedicada := is_dedicated_vps
	print("[Network] Falló la conexión (%s)." % ("ENet 24/7" if era_dedicada else "WebRTC P2P"))
	cerrar_conexion()
	if era_dedicada:
		error_red.emit("NO SE PUDO CONECTAR AL SERVIDOR OFICIAL 24/7.")
	else:
		error_red.emit("NO SE PUDO ESTABLECER CONEXIÓN P2P WEBRTC CON LA SALA.")

func _on_server_disconnected() -> void:
	var era_dedicada := is_dedicated_vps
	print("[Network] Se perdió la conexión (%s)." % ("ENet 24/7" if era_dedicada else "WebRTC P2P"))
	cerrar_conexion()
	if era_dedicada:
		error_red.emit("SE PERDIÓ LA CONEXIÓN CON EL SERVIDOR OFICIAL 24/7.")
	else:
		error_red.emit("EL ANFITRIÓN HA CERRADO LA PARTIDA.")

@rpc("any_peer", "call_local", "reliable")
func _rpc_registrar_jugador_en_host(peer_id: int, nombre: String) -> void:
	if not multiplayer.is_server():
		return
	var remitente := multiplayer.get_remote_sender_id()
	var id_real := remitente if remitente > 0 else peer_id
	var nombre_limpio := nombre.strip_edges()
	var existente := String(nombres_jugadores.get(id_real, "")).strip_edges()
	if nombre_limpio == "" or nombre_limpio == "Jugador" or nombre_limpio == "Conductor":
		nombre_limpio = existente if existente != "" else "Jugador"
	nombres_jugadores[id_real] = nombre_limpio

	var pm = get_node_or_null("/root/PlayersManager")
	if pm and pm.has_method("registrar_jugador"):
		pm.registrar_jugador(id_real, nombre_limpio, -1, id_real == 1)

	_sincronizar_con_red_manager()
	_rpc_sincronizar_lista_jugadores.rpc(nombres_jugadores, current_room_name, max_players_actual)

@rpc("authority", "call_local", "reliable")
func _rpc_sincronizar_lista_jugadores(diccionario_nombres: Dictionary, nombre_sala: String, cupo_max: int) -> void:
	_aplicar_diccionario_jugadores(diccionario_nombres)
	if nombre_sala != "":
		current_room_name = nombre_sala
	max_players_actual = clampi(cupo_max, 2, MAX_JUGADORES_SALA)

func _aplicar_diccionario_jugadores(diccionario_raw: Dictionary) -> void:
	if diccionario_raw.is_empty() and current_room_code != "":
		return
	# Copiar antes de limpiar: en el servidor el RPC local (call_local) puede recibir
	# el mismo Dictionary que `nombres_jugadores`; limpiarlo primero vaciaría la fuente.
	var nuevos: Dictionary = {}
	for k in diccionario_raw.keys():
		nuevos[int(k)] = String(diccionario_raw[k])
	nombres_jugadores.clear()
	for k in nuevos.keys():
		nombres_jugadores[k] = nuevos[k]
	if is_host and not is_dedicated_vps and not nombres_jugadores.has(1):
		nombres_jugadores[1] = _obtener_nombre_local()

	var pm = get_node_or_null("/root/PlayersManager")
	if pm:
		pm.jugadores_conectados.clear()
		var idx := 0
		for pid in nombres_jugadores.keys():
			pm.registrar_jugador(int(pid), String(nombres_jugadores[pid]), idx, int(pid) == 1)
			idx += 1

	_sincronizar_con_red_manager()
	lista_jugadores_actualizada.emit(nombres_jugadores)

func solicitar_inicio_partida() -> void:
	# Invitado P2P: pide al anfitrión que inicie la partida para todos.
	if is_host or is_dedicated_vps:
		return
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		_rpc_solicitar_inicio_partida.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_solicitar_inicio_partida() -> void:
	if not is_host or is_dedicated_vps or partida_en_curso:
		return
	var emisor := multiplayer.get_remote_sender_id()
	if emisor > 0 and not nombres_jugadores.has(emisor):
		return
	var es_mapa_editor := current_map_path.strip_edges() != "" or (current_map_name.strip_edges() != "" and current_map_name.strip_edges().to_lower() != "principal")
	var escena_destino := EDITOR_MAPAS_SCENE if es_mapa_editor else MULTIJUGADOR_SCENE
	iniciar_partida_multijugador(escena_destino, current_map_name, current_map_path)

func iniciar_partida_multijugador(escena_destino: String = MULTIJUGADOR_SCENE, map_name: String = "", map_path: String = "") -> void:
	if not is_host or is_dedicated_vps:
		return
	partida_en_curso = true
	var m_name := map_name if map_name.strip_edges() != "" else current_map_name
	var m_path := map_path if map_path.strip_edges() != "" else current_map_path
	var m_id := _extraer_id_mapa_de_ruta(m_path)
	if m_id == "":
		m_id = current_map_id
	_enviar_ws({
		"type": "start_game",
		"scene": escena_destino,
		"map_name": m_name,
		"map_id": m_id,
		"map_path": m_path
	})
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		_rpc_cargar_escena_multijugador.rpc(escena_destino, m_name, m_path)

@rpc("authority", "call_local", "reliable")
func _rpc_cargar_escena_multijugador(escena_destino: String, map_name: String = "", map_path: String = "") -> void:
	_cargar_escena_multijugador_local(escena_destino, map_name, map_path)

var _descargando_mapa_mp: bool = false
var _precarga_24_7_iniciada: bool = false
var _cache_ntmap_dedicado: Dictionary = {}
var _cache_recursos_mp: Dictionary = {}
var _cola_precarga_rutas: Array[String] = []
var _precarga_en_curso: String = ""
var _cache_objetos_precarga: Dictionary = {}
var _precarga_cooldown: float = 0.0

const CATALOGO_VEHICULOS_PRECARGA := {
	"T800_A": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T800_Alargada": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T800": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"800_Modular": "res://modelos3d/vehiculos/tractomulas/cabezotes/T800_Alargada/T800_A.tscn",
	"T680": "res://modelos3d/vehiculos/tractomulas/cabezotes/T680/T680.tscn",
	"Kodiak": "res://modelos3d/vehiculos/tractomulas/cabezotes/KODIAK/kodiak.tscn",
	"NPR": "res://modelos3d/vehiculos/NPR/npr.tscn",
	"Duster": "res://modelos3d/vehiculos/automoviles/Duster/duster.tscn",
	"Mespark": "res://modelos3d/vehiculos/automoviles/Mespark/mespark.tscn",
	"ToyotaHiace": "res://modelos3d/vehiculos/automoviles/toyota-hiace/hiage.tscn",
	"Hiage": "res://modelos3d/vehiculos/automoviles/toyota-hiace/hiage.tscn",
	"Pardo": "res://modelos3d/vehiculos/automoviles/Pardo/pardo.tscn",
	"Sprinter": "res://modelos3d/vehiculos/automoviles/sprinter/sprinter_repartidor.tscn"
}

func _obtener_ruta_vehiculo_local_precarga() -> String:
	var du := get_node_or_null("/root/DatosUsuario")
	var id_veh := "T800_A"
	if du:
		if "guardado_player_vehiculo_nombre" in du and str(du.guardado_player_vehiculo_nombre) != "":
			id_veh = str(du.guardado_player_vehiculo_nombre)
		elif "vehiculo_actual" in du and str(du.vehiculo_actual) != "":
			id_veh = str(du.vehiculo_actual)
	if not CATALOGO_VEHICULOS_PRECARGA.has(id_veh):
		for k in CATALOGO_VEHICULOS_PRECARGA.keys():
			if k.to_lower() in id_veh.to_lower() or id_veh.to_lower() in k.to_lower():
				id_veh = k
				break
	return String(CATALOGO_VEHICULOS_PRECARGA.get(id_veh, CATALOGO_VEHICULOS_PRECARGA["T800_A"]))

func precargar_recursos_sala_24_7() -> void:
	var ruta_veh := _obtener_ruta_vehiculo_local_precarga()
	_encolar_precarga_unica(ruta_veh)
	if _precarga_24_7_iniciada:
		return
	_precarga_24_7_iniciada = true
	for r in [
		CARGADOR_MAPAS_SCENE,
		"res://modelos3d/personajes/Jugador/JugadorVoxel.tscn",
		"res://mundo/editor_mapas/modelos/acera_latinoamericana.glb",
		"res://mundo/editor_mapas/modelos/poste_baranda_puente.glb",
		"res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_concreto_latino_albedo.png",
		"res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_concreto_latino_normal.png",
		"res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/prop_mat_hierro_fundido_vial_albedo.png",
		"res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/prop_mat_loseta_tactil_alerta_albedo.png",
		"res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/prop_mat_bolardo_urbano_latino_albedo.png"
	]:
		_encolar_precarga_unica(r)
	call_deferred("_precargar_ntmap_dedicado_bg")

func _encolar_precarga_unica(ruta: String) -> void:
	if ruta == "" or _cache_recursos_mp.has(ruta) or _cache_objetos_precarga.has(ruta):
		return
	if ResourceLoader.exists(ruta):
		_cache_recursos_mp[ruta] = true
		_cola_precarga_rutas.append(ruta)

func _procesar_precarga_secuencial(delta: float) -> void:
	if partida_en_curso:
		return
	var sc := get_tree().current_scene
	if sc == null or sc.name.contains("CargadorMapas") or sc.name.contains("Principal") or sc.name.contains("EditorMapas") or sc.name.contains("escena_carga") or sc.scene_file_path.contains("escena_carga"):
		return
	if has_node("/root/DatosUsuario"):
		var du_tr := get_node("/root/DatosUsuario")
		if "next_scene" in du_tr and not str(du_tr.next_scene).is_empty():
			return
	if _precarga_en_curso != "":
		var st := ResourceLoader.load_threaded_get_status(_precarga_en_curso)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var res_cargado = ResourceLoader.load_threaded_get(_precarga_en_curso)
			_cache_objetos_precarga[_precarga_en_curso] = res_cargado
			if res_cargado is PackedScene and has_node("/root/DatosUsuario"):
				var du := get_node("/root/DatosUsuario")
				if "escenas_precargadas" in du:
					du.escenas_precargadas[_precarga_en_curso] = res_cargado
			_precarga_en_curso = ""
			_precarga_cooldown = 0.25
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_precarga_en_curso = ""
			_precarga_cooldown = 0.25
		return
	if _precarga_cooldown > 0.0:
		_precarga_cooldown -= delta
		return
	if not _cola_precarga_rutas.is_empty():
		var siguiente: String = _cola_precarga_rutas.pop_front()
		if ResourceLoader.load_threaded_request(siguiente, "", false) == OK:
			_precarga_en_curso = siguiente

func _precargar_ntmap_dedicado_bg() -> void:
	# Desactivado en el hilo principal porque descomprimir y parsear ciudad_prueba_grande.ntmap
	# con JSON.parse_string() congelaba/crasheaba el juego al entrar a MainMenuModerno.
	return
	if not FileAccess.file_exists(DEDICATED_MAPA_DEFECTO):
		return
	var f_cab := FileAccess.open(DEDICATED_MAPA_DEFECTO, FileAccess.READ)
	if not f_cab:
		return
	var cabecera := f_cab.get_buffer(4)
	f_cab.close()
	var txt := ""
	if cabecera == "GCPF".to_utf8_buffer() or cabecera == PackedByteArray([0x28, 0xB5, 0x2F, 0xFD]):
		for modo in [FileAccess.COMPRESSION_ZSTD, FileAccess.COMPRESSION_GZIP]:
			var fc := FileAccess.open_compressed(DEDICATED_MAPA_DEFECTO, FileAccess.READ, modo)
			if fc:
				txt = fc.get_as_text()
				fc.close()
				if txt.strip_edges().begins_with("{"):
					break
	else:
		var fp := FileAccess.open(DEDICATED_MAPA_DEFECTO, FileAccess.READ)
		if fp:
			txt = fp.get_as_text()
			fp.close()
	if txt.strip_edges().begins_with("{"):
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary:
			_cache_ntmap_dedicado = parsed
			if has_node("/root/DatosUsuario"):
				var du := get_node("/root/DatosUsuario")
				if "mapa_coordenadas_cache" in du:
					du.mapa_coordenadas_cache[DEDICATED_MAPA_DEFECTO] = parsed

func obtener_ntmap_precargado(ruta: String) -> Dictionary:
	if ruta == DEDICATED_MAPA_DEFECTO and not _cache_ntmap_dedicado.is_empty():
		return _cache_ntmap_dedicado
	return {}

func obtener_recurso_precargado(ruta: String) -> Resource:
	if _cache_objetos_precarga.has(ruta):
		return _cache_objetos_precarga[ruta] as Resource
	if ResourceLoader.load_threaded_get_status(ruta) == ResourceLoader.THREAD_LOAD_LOADED:
		var res := ResourceLoader.load_threaded_get(ruta)
		if res:
			_cache_objetos_precarga[ruta] = res
			return res
	return null

func _cargar_escena_multijugador_local(escena_destino: String, map_name: String = "", map_path: String = "") -> void:
	# Compatibilidad con destinos antiguos que apuntaban al editor de mapas.
	if escena_destino.contains("EditorMapas.tscn"):
		escena_destino = CARGADOR_MAPAS_SCENE
	if get_tree().current_scene and get_tree().current_scene.scene_file_path == escena_destino:
		return
	if get_tree().root.get_node_or_null("PantallaCargaOnline") != null:
		return
	partida_en_curso = true
	if escena_destino.contains("CargadorMapas.tscn") or map_path != "":
		var ruta_resuelta := _resolver_ruta_mapa_local(map_path, map_name)
		if ruta_resuelta == "" and (map_name.strip_edges() != "" or _extraer_id_mapa_de_ruta(map_path) != ""):
			if not _descargando_mapa_mp:
				_descargar_mapa_y_cargar_escena(escena_destino, map_name, map_path)
			return
		_abrir_pantalla_carga_escena(escena_destino, map_name, ruta_resuelta, true)
	else:
		_abrir_pantalla_carga_escena(escena_destino, "", "", false)

func _abrir_pantalla_carga_escena(escena_destino: String, map_name: String, ruta_resuelta: String, es_editor: bool) -> void:
	if es_editor:
		Engine.set_meta("nt_editor_mapa_ruta", ruta_resuelta)
		Engine.set_meta("nt_editor_mapa_nombre", map_name)
		Engine.set_meta("nt_jugar_directo", true)
		Engine.set_meta("nt_mp_modo_activo", true)
	else:
		Engine.set_meta("nt_mp_modo_activo", false)
		Engine.set_meta("nt_editor_mapa_ruta", "")
		Engine.set_meta("nt_editor_mapa_nombre", "")
		Engine.set_meta("nt_jugar_directo", false)
		if Engine.has_meta("nt_mp_spawn_pos"):
			Engine.remove_meta("nt_mp_spawn_pos")
	partida_iniciada.emit(escena_destino)
	var escena_final := escena_destino if ResourceLoader.exists(escena_destino) else "res://mundo/principal/Principal.tscn"
	print("[Network/WebRTC] Cargando escena multijugador P2P con pantalla de carga: ", escena_final, " | Mapa: ", map_name, " | Ruta: ", ruta_resuelta)
	var script_carga: GDScript = load("res://interfaz/pantallas/multijugador/PantallaCargaOnline.gd")
	var pantalla: CanvasLayer = script_carga.new()
	pantalla.name = "PantallaCargaOnline"
	get_tree().root.add_child(pantalla)
	pantalla.call("iniciar_carga", escena_final, map_name)

func _descargar_mapa_y_cargar_escena(escena_destino: String, map_name: String, map_path: String) -> void:
	var repo_script := load("res://mundo/editor_mapas/RepositorioMapasComunidad.gd") as GDScript
	if not repo_script:
		partida_en_curso = false
		error_red.emit("NO SE PUDO CARGAR EL REPOSITORIO DE MAPAS.")
		return
	_descargando_mapa_mp = true
	var repo: Node = repo_script.new()
	add_child(repo)
	var id_mapa := _extraer_id_mapa_de_ruta(map_path)
	var on_item := func(item: Dictionary):
		if item.is_empty():
			_descargando_mapa_mp = false
			if is_instance_valid(repo):
				repo.queue_free()
			partida_en_curso = false
			error_red.emit("NO SE ENCONTRÓ EL MAPA '%s' EN LA BASE DE DATOS." % map_name.to_upper())
			return
		repo.call("descargar_y_preparar_async", item, func(res: Dictionary):
			_descargando_mapa_mp = false
			if is_instance_valid(repo):
				repo.queue_free()
			if res.get("exito", false):
				var ruta_dl := str(res.get("ruta_local", ""))
				if ruta_dl != "" and FileAccess.file_exists(ruta_dl):
					_abrir_pantalla_carga_escena(escena_destino, map_name, ruta_dl, true)
					return
			partida_en_curso = false
			error_red.emit(str(res.get("mensaje", "NO SE PUDO DESCARGAR EL MAPA DE LA SALA.")).to_upper())
		)
	if id_mapa != "":
		repo.call("buscar_mapa_por_id_async", id_mapa, on_item)
	else:
		repo.call("buscar_mapa_por_nombre_async", map_name, on_item)

func _extraer_id_mapa_de_ruta(map_path: String) -> String:
	var base := map_path.strip_edges().get_file().get_basename()
	if base.begins_with("com_"):
		return base.trim_prefix("com_")
	return ""

func _leer_nombre_ntmap(full: String) -> String:
	var f := FileAccess.open(full, FileAccess.READ)
	if not f:
		return ""
	var cabecera := f.get_buffer(4)
	var txt := ""
	if cabecera == "GCPF".to_utf8_buffer():
		f.close()
		var fc := FileAccess.open_compressed(full, FileAccess.READ, FileAccess.COMPRESSION_GZIP)
		if not fc:
			fc = FileAccess.open_compressed(full, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if fc:
			txt = fc.get_as_text()
			fc.close()
	else:
		f.seek(0)
		txt = f.get_as_text()
		f.close()
	var txt_trim := txt.strip_edges()
	if txt_trim.begins_with("{"):
		var parsed = JSON.parse_string(txt_trim)
		if typeof(parsed) == TYPE_DICTIONARY:
			return String(parsed.get("nombre", "")).strip_edges().to_lower()
	return ""

func _resolver_ruta_mapa_local(map_path: String, map_name: String) -> String:
	var carpetas := ["user://mapas", "user://mapas_comunidad_cache", "user://mapas_comunidad", "res://mundo/editor_mapas/mapas_defecto"]
	var nombre_archivo := map_path.strip_edges().get_file()
	# 1. Si viene un mapa de comunidad (com_<id>.ntmap), buscar ese archivo exacto primero
	if nombre_archivo.begins_with("com_") and nombre_archivo.ends_with(".ntmap"):
		for carpeta in carpetas:
			var candidata := String(carpeta).path_join(nombre_archivo)
			if FileAccess.file_exists(candidata):
				return candidata
	# 2. Si existe la ruta exacta pasada (por ejemplo, en el PC del Host o ruta compartida)
	if map_path != "" and FileAccess.file_exists(map_path):
		return map_path
	var objetivo := map_name.strip_edges().to_lower()
	if objetivo == "":
		return ""
	# 3. Priorizar mapas de comunidad (com_*.ntmap) que coincidan por nombre para evitar colisión con borradores locales
	var coincidencia_local := ""
	for carpeta in carpetas:
		var dir := DirAccess.open(carpeta)
		if not dir:
			continue
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir() and fname.ends_with(".ntmap"):
				var full: String = String(carpeta).path_join(fname)
				var es_comunidad := fname.begins_with("com_")
				var coincide := (fname.get_basename().to_lower() == objetivo) or (_leer_nombre_ntmap(full) == objetivo)
				if coincide:
					if es_comunidad:
						dir.list_dir_end()
						return full
					if coincidencia_local == "":
						coincidencia_local = full
			fname = dir.get_next()
		dir.list_dir_end()
	return coincidencia_local

# ─────────────────────────────────────────────────────────────────────────────
# UTILIDADES Y LIMPIEZA
# ─────────────────────────────────────────────────────────────────────────────

func _limpiar_solo_webrtc() -> void:
	_enet_conectando = false
	_enet_connect_timer = 0.0
	partida_en_curso = false
	_descargando_mapa_mp = false
	is_host = false
	is_dedicated_vps = false
	current_room_code = ""
	current_room_name = ""
	current_map_name = ""
	current_map_id = ""
	current_map_path = ""
	max_players_actual = MAX_JUGADORES_SALA
	nombres_jugadores.clear()
	for pc in _peers_rtc.values():
		if pc:
			pc.close()
	_peers_rtc.clear()
	_remote_desc_set.clear()
	_pending_candidates.clear()
	_rtc_connect_timers.clear()
	_rtc_retries.clear()
	_rtc_offerer.clear()
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer = null
	if webrtc_peer:
		webrtc_peer.close()
		webrtc_peer = null

func cerrar_conexion() -> void:
	if _ws and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN and current_room_code != "":
		_ws.send_text(JSON.stringify({"type": "leave_room"}))
	_limpiar_solo_webrtc()
	Engine.set_meta("nt_mp_modo_activo", false)
	var pm = get_node_or_null("/root/PlayersManager")
	if pm and pm.has_method("limpiar"):
		pm.limpiar()

func _obtener_nombre_local() -> String:
	var datos = get_node_or_null("/root/DatosUsuario")
	if datos and "nombre_usuario" in datos and String(datos.nombre_usuario).strip_edges() != "":
		return String(datos.nombre_usuario).strip_edges()
	var pm = get_node_or_null("/root/PlayersManager")
	if pm and "player_name" in pm and String(pm.player_name).strip_edges() != "":
		return String(pm.player_name).strip_edges()
	return "Conductor"

func _sincronizar_con_red_manager() -> void:
	var red = get_node_or_null("/root/RedManager")
	if red:
		red.nombres_jugadores = nombres_jugadores.duplicate()
		red.is_host = is_host
		red.current_room = current_room_code

func get_ip_address() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168."):
			return ip
	for ip in IP.get_local_addresses():
		if not ip.contains(":") and ip != "127.0.0.1" and not ip.begins_with("169.254."):
			return ip
	return "127.0.0.1"
