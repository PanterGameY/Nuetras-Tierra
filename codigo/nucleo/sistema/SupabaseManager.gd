extends Node

## SupabaseManager.gd — Cliente oficial de Supabase Auth (OAuth PKCE Google & Discord) y PostgREST (`public.perfiles`)

signal auth_exito(usuario: Dictionary)
signal auth_error(mensaje: String)
signal sesion_refrescada(exito: bool)
signal perfil_cargado(perfil: Dictionary)
signal perfil_guardado(ok: bool)
signal comunidad_actualizada(jugadores: Array, ok: bool)
signal busqueda_jugadores_completada(resultados: Array, ok: bool)
signal amigos_actualizados(amigos: Array, solicitudes_recibidas: Array, solicitudes_enviadas: Array, ok: bool)
signal solicitud_amistad_resultado(ok: bool, mensaje: String, amigo_id: String)
signal solicitud_respondida(ok: bool, accion: String, amigo_id: String)

const SUPABASE_URL := "https://hndlwmvezampajbmpqae.supabase.co"
const SUPABASE_KEY := "sb_publishable_Cw95N8YDQNhc4zDGTE__Yg_C_Xj0IP4"
const LOCAL_CALLBACK_PORT := 54321
const PC_REDIRECT_URL := "http://127.0.0.1:54321/callback"
const MOBILE_REDIRECT_URL := "nuestratierra://auth/callback"
const SESSION_PATH := "user://supabase_session.cfg"

var access_token: String = ""
var refresh_token: String = ""
var user_id: String = ""
var user_email: String = ""
var user_provider: String = ""
var user_discord_id: String = ""
var user_metadata: Dictionary = {}

var _pkce_verifier: String = ""
var _oauth_provider_pendiente: String = ""
var _tcp_server: TCPServer = null
var _tcp_clients: Array[StreamPeerTCP] = []
var _http_auth: HTTPRequest = null
var _http_rest: HTTPRequest = null
var sesion_cerrada_manualmente: bool = false
var _sincronizando_desde_nube: bool = false
var _sync_pendiente: bool = false
var perfil_sincronizado: bool = false
var _obtener_perfil_en_vuelo: bool = false
var _godot_app_java = null
var _deeplink_java = null

func _ready() -> void:
	_http_auth = HTTPRequest.new()
	_http_auth.name = "SupabaseAuthHTTP"
	add_child(_http_auth)

	_http_rest = HTTPRequest.new()
	_http_rest.name = "SupabaseRestHTTP"
	add_child(_http_rest)

	if OS.has_feature("android"):
		_deeplink_java = JavaClassWrapper.wrap("com.panterstudio.nuestratierra.DeepLinkActivity")
		_godot_app_java = JavaClassWrapper.wrap("com.godot.game.GodotApp")

	_cargar_sesion_local()
	_revisar_deep_link_android()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_revisar_deep_link_android()

func _process(_delta: float) -> void:
	if OS.has_feature("android") and not _oauth_provider_pendiente.is_empty():
		_revisar_deep_link_android()

	if _tcp_server == null or not _tcp_server.is_listening():
		return

	while _tcp_server.is_connection_available():
		var cli := _tcp_server.take_connection()
		if cli:
			_tcp_clients.append(cli)

	for i in range(_tcp_clients.size() - 1, -1, -1):
		var cli := _tcp_clients[i]
		cli.poll()
		if cli.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			var avail := cli.get_available_bytes()
			if avail > 0:
				var req_str := cli.get_utf8_string(avail)
				_tcp_clients.remove_at(i)
				_manejar_http_callback_local(cli, req_str)
				if _tcp_server == null:
					return
		elif cli.get_status() != StreamPeerTCP.STATUS_CONNECTING:
			_tcp_clients.remove_at(i)

func esta_autenticado() -> bool:
	return not access_token.is_empty() and not user_id.is_empty()

# ── OAUTH PKCE (GOOGLE & DISCORD) ─────────────────────────────────────────

func iniciar_sesion_oauth(proveedor: String) -> void:
	var prov := proveedor.strip_edges().to_lower()
	if prov != "google" and prov != "discord":
		auth_error.emit("Proveedor OAuth no soportado: " + prov)
		return

	_oauth_provider_pendiente = prov
	_pkce_verifier = _generar_pkce_verifier()
	var challenge := _generar_pkce_challenge(_pkce_verifier)

	var redirect_uri := MOBILE_REDIRECT_URL if _es_movil() else PC_REDIRECT_URL
	if not _es_movil():
		if not _iniciar_servidor_local():
			auth_error.emit("No se pudo abrir el puerto local %d. Cierra otra ventana del juego o revisa tu firewall e inténtalo de nuevo." % LOCAL_CALLBACK_PORT)
			return

	var url := "%s/auth/v1/authorize?provider=%s&redirect_to=%s&code_challenge=%s&code_challenge_method=s256" % [
		SUPABASE_URL,
		prov.uri_encode(),
		redirect_uri.uri_encode(),
		challenge.uri_encode()
	]
	if prov == "google":
		url += "&query_params=" + "prompt=select_account".uri_encode()

	var err := OS.shell_open(url)
	if err != OK:
		_detener_servidor_local()
		auth_error.emit("No se pudo abrir el navegador para iniciar sesión con %s." % prov.capitalize())

func procesar_callback_url(callback_url: String) -> void:
	if callback_url.is_empty():
		return
	_oauth_provider_pendiente = ""
	var code := _extraer_parametro_url(callback_url, "code")
	if not code.is_empty():
		_intercambiar_codigo_pkce(code)
		return
	var err_desc := _extraer_parametro_url(callback_url, "error_description")
	if not err_desc.is_empty():
		auth_error.emit(err_desc.uri_decode())
		return
	var tok := _extraer_parametro_url(callback_url, "access_token")
	if not tok.is_empty():
		access_token = tok
		refresh_token = _extraer_parametro_url(callback_url, "refresh_token")
		_obtener_usuario_actual()

func cerrar_sesion() -> void:
	sesion_cerrada_manualmente = true
	perfil_sincronizado = false
	access_token = ""
	refresh_token = ""
	user_id = ""
	user_email = ""
	user_provider = ""
	user_discord_id = ""
	user_metadata = {}
	if FileAccess.file_exists(SESSION_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SESSION_PATH))
	if has_node("/root/DatosUsuario"):
		var du := get_node("/root/DatosUsuario")
		du.id_usuario = ""
		du.firebase_uid = ""
		du.id_publico_numero = 0
		du.nombre_usuario = ""
		du.email_usuario = ""
		du.discord_username = ""
		du.proveedor_auth = ""
		if du.has_method("_emit_nombre_usuario_actualizado"):
			du._emit_nombre_usuario_actualizado()
		du.save_local(true)

func cancelar_oauth_pendiente() -> void:
	_oauth_provider_pendiente = ""
	_pkce_verifier = ""
	_detener_servidor_local()

func refrescar_sesion() -> void:
	if refresh_token.is_empty():
		sesion_refrescada.emit(false)
		return
	var url := "%s/auth/v1/token?grant_type=refresh_token" % SUPABASE_URL
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Content-Type: application/json"
	]
	var body := JSON.stringify({"refresh_token": refresh_token})
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		var json = JSON.parse_string(resp_body.get_string_from_utf8())
		if status >= 200 and status < 300 and json is Dictionary and json.has("access_token"):
			sesion_cerrada_manualmente = false
			_aplicar_respuesta_sesion(json)
			sesion_refrescada.emit(true)
		else:
			if status == 400 or status == 401:
				cerrar_sesion()
			sesion_refrescada.emit(false)
	)
	var err := http.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()
		sesion_refrescada.emit(false)

func _es_movil() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios")

func _revisar_deep_link_android() -> void:
	if _deeplink_java == null:
		return
	var url := str(_deeplink_java.consumePendingDeepLink()).strip_edges()
	if not url.is_empty() and url.begins_with("nuestratierra://"):
		print("[SupabaseManager] Deep link Android recibido: ", url)
		procesar_callback_url(url)

func _iniciar_servidor_local() -> bool:
	_detener_servidor_local()
	_tcp_server = TCPServer.new()
	var err := _tcp_server.listen(LOCAL_CALLBACK_PORT, "127.0.0.1")
	if err != OK:
		push_warning("[SupabaseManager] No se pudo abrir puerto local %d (err=%d)" % [LOCAL_CALLBACK_PORT, err])
		_tcp_server = null
		return false
	return true

func _detener_servidor_local() -> void:
	for c in _tcp_clients:
		if c:
			c.disconnect_from_host()
	_tcp_clients.clear()
	if _tcp_server:
		_tcp_server.stop()
		_tcp_server = null

func _manejar_http_callback_local(cli: StreamPeerTCP, req_str: String) -> void:
	var primera_linea := req_str.split("\n")[0] if not req_str.is_empty() else ""
	var partes := primera_linea.split(" ")
	var ruta := partes[1] if partes.size() >= 2 else "/"

	# Ignorar peticiones del favicon
	if ruta.begins_with("/favicon"):
		cli.put_data("HTTP/1.1 204 No Content\r\nConnection: close\r\n\r\n".to_utf8_buffer())
		cli.disconnect_from_host()
		return

	var code := _extraer_parametro_url(ruta, "code")
	var err_msg := _extraer_parametro_url(ruta, "error_description")

	var html := ""
	if not code.is_empty():
		html = "<html><body style='background:#0f1114;color:#e0e5ec;font-family:sans-serif;text-align:center;padding:60px'><h2>&#x2705; Sesi&oacute;n iniciada en Nuestra Tierra</h2><p>Ya puedes cerrar esta pesta&ntilde;a y volver al juego.</p><script>setTimeout(()=>window.close(),1200)</script></body></html>"
	else:
		html = "<html><body style='background:#0f1114;color:#e0706c;font-family:sans-serif;text-align:center;padding:60px'><h2>Error al iniciar sesi&oacute;n</h2><p>Puedes cerrar esta pesta&ntilde;a e intentar de nuevo.</p></body></html>"

	var body_bytes := html.to_utf8_buffer()
	var resp := "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % body_bytes.size()
	cli.put_data(resp.to_utf8_buffer() + body_bytes)
	cli.disconnect_from_host()
	_detener_servidor_local()

	if not code.is_empty():
		_intercambiar_codigo_pkce(code)
	elif not err_msg.is_empty():
		auth_error.emit(err_msg.uri_decode())
	else:
		auth_error.emit("No se recibió el código de autorización de Supabase.")

func _intercambiar_codigo_pkce(code: String) -> void:
	# Dar un breve respiro en Android al volver del navegador para que la red esté lista
	if OS.has_feature("android") and get_tree():
		await get_tree().create_timer(0.25).timeout

	var url := "%s/auth/v1/token?grant_type=pkce" % SUPABASE_URL
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Content-Type: application/json"
	]
	var body := JSON.stringify({
		"auth_code": code,
		"code_verifier": _pkce_verifier
	})

	_enviar_pkce_con_reintentos(url, headers, body, 1)

func _enviar_pkce_con_reintentos(url: String, headers: Array, body: String, intento: int) -> void:
	var http := HTTPRequest.new()
	http.use_threads = true
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(func(res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS and intento < 3:
			push_warning("[SupabaseManager] Reintentando PKCE tras fallo de transporte (res=%d, intento=%d)" % [res, intento])
			if get_tree():
				await get_tree().create_timer(0.6).timeout
			_enviar_pkce_con_reintentos(url, headers, body, intento + 1)
			return
		if res != HTTPRequest.RESULT_SUCCESS:
			push_warning("[SupabaseManager] Error de transporte PKCE (res=%d)" % res)
			auth_error.emit("Error de red al intercambiar token PKCE (res=%d)." % res)
			return
		var txt := resp_body.get_string_from_utf8()
		var json = JSON.parse_string(txt)
		if status >= 200 and status < 300 and json is Dictionary and json.has("access_token"):
			print("[SupabaseManager] Sesión PKCE iniciada correctamente.")
			_aplicar_respuesta_sesion(json)
		else:
			var msg := "Error de autenticación (%d)" % status
			if json is Dictionary:
				msg = str(json.get("error_description", json.get("msg", json.get("error", msg))))
			push_warning("[SupabaseManager] Error PKCE (%d): %s" % [status, txt])
			auth_error.emit(msg)
	)
	var err := http.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()
		if intento < 3:
			push_warning("[SupabaseManager] Reintentando http.request PKCE (err=%d, intento=%d)" % [err, intento])
			if get_tree():
				await get_tree().create_timer(0.6).timeout
			_enviar_pkce_con_reintentos(url, headers, body, intento + 1)
			return
		push_warning("[SupabaseManager] Fallo http.request PKCE (err=%d)" % err)
		auth_error.emit("Error de red al intercambiar token PKCE (err=%d)." % err)

func _obtener_usuario_actual() -> void:
	var url := "%s/auth/v1/user" % SUPABASE_URL
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token
	]
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		var json = JSON.parse_string(resp_body.get_string_from_utf8())
		if status >= 200 and status < 300 and json is Dictionary and json.has("id"):
			_aplicar_datos_usuario(json)
		else:
			auth_error.emit("No se pudo obtener el usuario de Supabase.")
	)
	http.request(url, headers, HTTPClient.METHOD_GET)

func _aplicar_respuesta_sesion(json: Dictionary) -> void:
	access_token = str(json.get("access_token", ""))
	refresh_token = str(json.get("refresh_token", ""))
	var usr = json.get("user", {})
	if usr is Dictionary and usr.has("id"):
		_aplicar_datos_usuario(usr)
	else:
		_obtener_usuario_actual()

func _aplicar_datos_usuario(usr: Dictionary) -> void:
	user_id = str(usr.get("id", ""))
	user_email = str(usr.get("email", ""))
	var app_meta = usr.get("app_metadata", {})
	if app_meta is Dictionary:
		user_provider = str(app_meta.get("provider", _oauth_provider_pendiente))
	if user_provider.is_empty():
		user_provider = _oauth_provider_pendiente
	var meta = usr.get("user_metadata", {})
	user_metadata = meta if meta is Dictionary else {}
	_guardar_sesion_local()

	var nombre := str(user_metadata.get("full_name", user_metadata.get("name", user_metadata.get("preferred_username", ""))))
	if nombre.is_empty():
		nombre = user_email.split("@")[0] if not user_email.is_empty() else "Conductor"

	var discord_handle := ""
	if user_provider == "discord":
		user_discord_id = str(user_metadata.get("provider_id", user_metadata.get("sub", "")))
		var claims = user_metadata.get("custom_claims", {})
		if claims is Dictionary:
			discord_handle = str(claims.get("global_name", claims.get("username", "")))
		if discord_handle.is_empty():
			discord_handle = str(user_metadata.get("preferred_username", user_metadata.get("name", user_metadata.get("full_name", ""))))
	else:
		user_discord_id = ""

	var avatar := str(user_metadata.get("avatar_url", user_metadata.get("picture", "")))
	if not avatar.is_empty():
		descargar_y_aplicar_avatar(avatar)

	# Sincronizar con DatosUsuario (manteniendo nombre editable y correo/Discord debajo)
	if has_node("/root/DatosUsuario"):
		var du := get_node("/root/DatosUsuario")
		var uid_anterior := str(du.firebase_uid)
		var cambio_cuenta: bool = (not uid_anterior.is_empty() and uid_anterior != user_id)
		if cambio_cuenta:
			du.dinero = 0.0
			du.esmeraldas = 0
			du.experiencia = 0
			du.nivel = 0
			du.nombre_usuario = ""
			du.vehiculos_comprados = {}
			du.vehiculos_personalizados = {}
			du.mapas_comprados = []
			du.remolques_activos = {}
			du.id_usuario = ""
			du.id_publico_numero = 0
		du.tutorial_completado = true
		du.firebase_uid = user_id
		du.email_usuario = user_email
		if not discord_handle.is_empty():
			du.discord_username = discord_handle
		du.proveedor_auth = "supabase_" + user_provider
		var nombre_previo := str(du.nombre_usuario)
		if _es_nombre_generico(nombre_previo):
			du.nombre_usuario = nombre
		if du.has_method("needs_public_id_assignment") and du.needs_public_id_assignment():
			du.set_public_id_number(1, false, false)
		_sincronizando_desde_nube = true
		du.save_local(true)
		_sincronizando_desde_nube = false
		if du.nombre_usuario != nombre_previo and du.has_method("_emit_nombre_usuario_actualizado"):
			du._emit_nombre_usuario_actualizado()

	perfil_sincronizado = false
	auth_exito.emit({
		"id": user_id,
		"email": user_email,
		"nombre": nombre,
		"avatar_url": avatar,
		"provider": user_provider
	})
	obtener_perfil()

# ── BASE DE DATOS POSTGREST (public.perfiles) ─────────────────────────────

func obtener_perfil(es_reintento: bool = false) -> void:
	if not esta_autenticado():
		perfil_cargado.emit({})
		return
	perfil_sincronizado = false
	_obtener_perfil_en_vuelo = true
	var url := "%s/rest/v1/perfiles?id=eq.%s&select=*" % [SUPABASE_URL, user_id.uri_encode()]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token
	]
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		_obtener_perfil_en_vuelo = false
		var json = JSON.parse_string(resp_body.get_string_from_utf8())
		var rows: int = (json as Array).size() if json is Array else -1
		print("[SupabaseManager] obtener_perfil status=", status, " rows=", rows, " res=", res)
		if status == 401 and not es_reintento and not refresh_token.is_empty():
			var _cb_ref := func(exito: bool) -> void:
				if exito and not perfil_sincronizado and not _obtener_perfil_en_vuelo:
					obtener_perfil(true)
				elif not exito:
					perfil_sincronizado = true
					perfil_cargado.emit({})
			sesion_refrescada.connect(_cb_ref, CONNECT_ONE_SHOT)
			refrescar_sesion()
			return
		if status >= 200 and status < 300 and json is Array and json.size() > 0:
			var p: Dictionary = json[0]
			_sincronizar_perfil_a_datos_usuario(p)
			perfil_sincronizado = true
			perfil_cargado.emit(p)
		else:
			perfil_sincronizado = true
			perfil_cargado.emit({})
	)
	var err := http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		http.queue_free()
		_obtener_perfil_en_vuelo = false
		perfil_sincronizado = true
		perfil_cargado.emit({})

func programar_guardado_perfil() -> void:
	if _sincronizando_desde_nube or not esta_autenticado():
		return
	if _sync_pendiente:
		return
	_sync_pendiente = true
	var tree := get_tree()
	if tree:
		await tree.create_timer(2.0).timeout
	_sync_pendiente = false
	if esta_autenticado():
		guardar_perfil()

func guardar_perfil(campos: Dictionary = {}) -> void:
	if not esta_autenticado():
		return
	var payload := campos.duplicate()
	if payload.is_empty() and has_node("/root/DatosUsuario"):
		var du := get_node("/root/DatosUsuario")
		payload = {
			"nombre": du.nombre_usuario,
			"correo": du.email_usuario,
			"discord_usuario": du.discord_username,
			"proveedor": du.proveedor_auth,
			"monedas": int(du.dinero),
			"esmeraldas": int(du.esmeraldas),
			"nivel": int(du.nivel),
			"experiencia": int(du.experiencia),
			"pase_elite_activo": bool(du.pase_elite_activo),
			"pase_elite_desde": str(du.pase_elite_desde),
			"pase_elite_ultimo_reclamo": str(du.pase_elite_ultimo_reclamo),
			"pase_elite_dias_reclamados": int(du.pase_elite_dias_reclamados),
			"vehiculos_comprados": du.vehiculos_comprados,
			"vehiculos_personalizados": du.vehiculos_personalizados,
			"mapas_comprados": du.mapas_comprados,
			"licencias": {
				"automovil": bool(du.licencia_automovil),
				"camion": bool(du.licencia_camion),
				"carga_delicada": bool(du.licencia_carga_delicada),
				"carga_sobredimensionada": bool(du.licencia_carga_sobredimensionada),
				"c1": bool(du.licencia_c1),
				"c2": bool(du.licencia_c2),
				"c3": bool(du.licencia_c3)
			}
		}
	if not user_discord_id.is_empty():
		payload["discord_id"] = user_discord_id
	payload["actualizado_en"] = Time.get_datetime_string_from_system(true)

	var url := "%s/rest/v1/perfiles?id=eq.%s" % [SUPABASE_URL, user_id.uri_encode()]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token,
		"Content-Type: application/json",
		"Prefer: return=representation"
	]
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, _resp_body: PackedByteArray):
		http.queue_free()
		perfil_guardado.emit(status >= 200 and status < 300)
	)
	http.request(url, headers, HTTPClient.METHOD_PATCH, JSON.stringify(payload))

func actualizar_presencia() -> void:
	if not esta_autenticado():
		return
	var url := "%s/rest/v1/perfiles?id=eq.%s" % [SUPABASE_URL, user_id.uri_encode()]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token,
		"Content-Type: application/json",
		"Prefer: return=minimal"
	]
	var payload := {
		"actualizado_en": Time.get_datetime_string_from_system(true)
	}
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, _resp_body: PackedByteArray):
		http.queue_free()
		if status == 401 and not refresh_token.is_empty():
			refrescar_sesion()
	)
	http.request(url, headers, HTTPClient.METHOD_PATCH, JSON.stringify(payload))

func obtener_jugadores_conectados(minutos_ventana: int = 3) -> void:
	_consultar_jugadores_conectados_interno(minutos_ventana, esta_autenticado())

func _consultar_jugadores_conectados_interno(minutos_ventana: int, usar_token_usuario: bool) -> void:
	var url := "%s/rest/v1/perfiles?select=id,nombre,nivel,discord_usuario,proveedor,avatar_url,actualizado_en&order=actualizado_en.desc&limit=50" % SUPABASE_URL
	var bearer := access_token if (usar_token_usuario and esta_autenticado()) else SUPABASE_KEY
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + bearer
	]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		if status == 401 and usar_token_usuario:
			if not refresh_token.is_empty():
				refrescar_sesion()
			_consultar_jugadores_conectados_interno(minutos_ventana, false)
			return
		if status < 200 or status >= 300:
			comunidad_actualizada.emit([], false)
			return
		var json = JSON.parse_string(resp_body.get_string_from_utf8())
		if not (json is Array):
			comunidad_actualizada.emit([], false)
			return
		var ref_unix := _extraer_unix_header_date(hdrs)
		if ref_unix <= 0:
			ref_unix = int(Time.get_unix_time_from_system())
		var ventana_seg := maxi(minutos_ventana, 1) * 60
		var activos: Array = []
		for item in json:
			if not (item is Dictionary):
				continue
			var ts_str := str(item.get("actualizado_en", "")).strip_edges()
			if ts_str.is_empty():
				continue
			var item_unix := _iso_a_unix(ts_str)
			if item_unix <= 0:
				continue
			# Acepta activos dentro de la ventana respecto al reloj del servidor (o futuros si el cliente tenía reloj adelantado)
			if (ref_unix - item_unix) <= ventana_seg:
				activos.append(item)
		comunidad_actualizada.emit(activos, true)
	)
	http.request(url, headers, HTTPClient.METHOD_GET)

func _extraer_unix_header_date(hdrs: PackedStringArray) -> int:
	for h in hdrs:
		var lower := h.to_lower()
		if lower.begins_with("date:"):
			var val := h.substr(5).strip_edges()
			return _http_date_a_unix(val)
	return 0

func _http_date_a_unix(date_str: String) -> int:
	# Ej: "Wed, 25 Nov 2026 04:16:23 GMT"
	var partes := date_str.replace(",", "").split(" ", false)
	if partes.size() < 5:
		return 0
	var meses := {
		"Jan": 1, "Feb": 2, "Mar": 3, "Apr": 4, "May": 5, "Jun": 6,
		"Jul": 7, "Aug": 8, "Sep": 9, "Oct": 10, "Nov": 11, "Dec": 12
	}
	var dia := int(partes[1])
	var mes := int(meses.get(partes[2], 0))
	var anio := int(partes[3])
	var hms := partes[4].split(":")
	if mes == 0 or hms.size() < 3:
		return 0
	var dt := {
		"year": anio, "month": mes, "day": dia,
		"hour": int(hms[0]), "minute": int(hms[1]), "second": int(hms[2])
	}
	return int(Time.get_unix_time_from_datetime_dict(dt))

func _iso_a_unix(iso_str: String) -> int:
	var limpia := iso_str.strip_edges()
	var idx_dot := limpia.find(".")
	if idx_dot != -1:
		limpia = limpia.substr(0, idx_dot)
	var idx_plus := limpia.find("+")
	if idx_plus != -1:
		limpia = limpia.substr(0, idx_plus)
	if limpia.ends_with("Z"):
		limpia = limpia.substr(0, limpia.length() - 1)
	return int(Time.get_unix_time_from_datetime_string(limpia))

func _es_nombre_generico(n: String) -> bool:
	var u := n.strip_edges().to_upper()
	return u.is_empty() or u == "CONDUCTOR" or u == "INVITADO" or u == "INVITADO_PRUEBA"

func _sincronizar_perfil_a_datos_usuario(p: Dictionary) -> void:
	if not has_node("/root/DatosUsuario"):
		return
	_sincronizando_desde_nube = true
	var du := get_node("/root/DatosUsuario")
	print("[SupabaseManager] _sincronizar_perfil_a_datos_usuario nombre=", p.get("nombre"), " nivel=", p.get("nivel"), " monedas=", p.get("monedas"))
	var nombre_previo := str(du.nombre_usuario)
	var num_id := int(p.get("numero_id", p.get("id_numerico", p.get("public_id_number", 0))))
	if num_id > 0 and du.has_method("set_public_id_number"):
		du.set_public_id_number(num_id, false, false)
	var nombre_nube := str(p.get("nombre", "")).strip_edges() if p.get("nombre") != null else ""
	if not _es_nombre_generico(nombre_nube):
		du.nombre_usuario = nombre_nube
	elif _es_nombre_generico(nombre_previo):
		var discord_nube := str(p.get("discord_usuario", "")).strip_edges() if p.get("discord_usuario") != null else ""
		var fallback_meta := str(user_metadata.get("full_name", user_metadata.get("name", user_metadata.get("preferred_username", "")))).strip_edges()
		var candidato := ""
		if not _es_nombre_generico(discord_nube):
			candidato = discord_nube
		elif not _es_nombre_generico(fallback_meta):
			candidato = fallback_meta
		elif not user_email.is_empty():
			candidato = user_email.split("@")[0]
		if not _es_nombre_generico(candidato):
			du.nombre_usuario = candidato
	if p.has("correo") and p["correo"] != null and not str(p["correo"]).is_empty():
		du.email_usuario = str(p["correo"])
	if p.has("discord_usuario") and p["discord_usuario"] != null and not str(p["discord_usuario"]).is_empty():
		du.discord_username = str(p["discord_usuario"])
	if p.has("monedas") and p["monedas"] != null:
		du.dinero = float(p["monedas"])
	if p.has("esmeraldas") and p["esmeraldas"] != null:
		du.esmeraldas = int(p["esmeraldas"])
	if p.has("nivel") and p["nivel"] != null:
		du.nivel = int(p["nivel"])
	if p.has("experiencia") and p["experiencia"] != null:
		du.experiencia = int(p["experiencia"])
	if p.has("pase_elite_activo") and p["pase_elite_activo"] != null:
		du.pase_elite_activo = bool(p["pase_elite_activo"])
	if p.has("pase_elite_desde") and p["pase_elite_desde"] != null:
		du.pase_elite_desde = str(p["pase_elite_desde"])
	if p.has("pase_elite_ultimo_reclamo") and p["pase_elite_ultimo_reclamo"] != null:
		du.pase_elite_ultimo_reclamo = str(p["pase_elite_ultimo_reclamo"])
	if p.has("pase_elite_dias_reclamados") and p["pase_elite_dias_reclamados"] != null:
		du.pase_elite_dias_reclamados = int(p["pase_elite_dias_reclamados"])
	if p.has("vehiculos_comprados") and p["vehiculos_comprados"] is Dictionary:
		du.vehiculos_comprados = p["vehiculos_comprados"]
	if p.has("vehiculos_personalizados") and p["vehiculos_personalizados"] is Dictionary:
		du.vehiculos_personalizados = p["vehiculos_personalizados"]
	if p.has("mapas_comprados") and p["mapas_comprados"] is Array and "mapas_comprados" in du:
		du.mapas_comprados = p["mapas_comprados"]
	if p.has("licencias") and p["licencias"] is Dictionary:
		var lic: Dictionary = p["licencias"]
		du.licencia_automovil = bool(lic.get("automovil", false))
		du.licencia_camion = bool(lic.get("camion", false))
		du.licencia_carga_delicada = bool(lic.get("carga_delicada", false))
		du.licencia_carga_sobredimensionada = bool(lic.get("carga_sobredimensionada", false))
		du.licencia_c1 = bool(lic.get("c1", false))
		du.licencia_c2 = bool(lic.get("c2", false))
		du.licencia_c3 = bool(lic.get("c3", false))
	if p.has("avatar_url") and p["avatar_url"] != null and not str(p["avatar_url"]).is_empty() and du.avatar_path.is_empty():
		descargar_y_aplicar_avatar(str(p["avatar_url"]))
	du.save_local(true)
	_sincronizando_desde_nube = false
	if du.nombre_usuario != nombre_previo and du.has_method("_emit_nombre_usuario_actualizado"):
		du._emit_nombre_usuario_actualizado()

func descargar_y_aplicar_avatar(url_avatar: String) -> void:
	var url_limpia := url_avatar.strip_edges()
	if url_limpia.is_empty():
		return
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if status < 200 or status >= 300 or body.is_empty():
			return
		var img := _decodificar_imagen_avatar(body)
		if img == null or img.is_empty():
			return
		var local_path := "user://avatar_oauth.png"
		img.save_png(local_path)
		var tex := ImageTexture.create_from_image(img)
		if has_node("/root/DatosUsuario"):
			var du := get_node("/root/DatosUsuario")
			du.avatar_path = local_path
			if du.has_method("set_avatar_texture"):
				du.set_avatar_texture(tex, false)
			else:
				du.avatar_texture = tex
				if du.has_signal("avatar_cambiada"):
					du.avatar_cambiada.emit(tex)
			if du.has_method("save_local"):
				du.save_local()
	)
	http.request(url_limpia, [], HTTPClient.METHOD_GET)

func _decodificar_imagen_avatar(body: PackedByteArray) -> Image:
	var img := Image.new()
	if body.size() >= 8 and body[0] == 0x89 and body[1] == 0x50 and body[2] == 0x4E and body[3] == 0x47:
		if img.load_png_from_buffer(body) == OK:
			return img
	if body.size() >= 3 and body[0] == 0xFF and body[1] == 0xD8 and body[2] == 0xFF:
		if img.load_jpg_from_buffer(body) == OK:
			return img
	if body.size() >= 12 and body.slice(0, 4).get_string_from_ascii() == "RIFF" and body.slice(8, 12).get_string_from_ascii() == "WEBP":
		if img.load_webp_from_buffer(body) == OK:
			return img
	if img.load_png_from_buffer(body) == OK:
		return img
	if img.load_webp_from_buffer(body) == OK:
		return img
	if img.load_jpg_from_buffer(body) == OK:
		return img
	return null

# ── PERSISTENCIA LOCAL DE SESIÓN Y UTILIDADES PKCE ────────────────────────

func _guardar_sesion_local() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("supabase", "access_token", access_token)
	cfg.set_value("supabase", "refresh_token", refresh_token)
	cfg.set_value("supabase", "user_id", user_id)
	cfg.set_value("supabase", "email", user_email)
	cfg.set_value("supabase", "provider", user_provider)
	cfg.save(SESSION_PATH)

func _cargar_sesion_local() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) != OK:
		return
	access_token = str(cfg.get_value("supabase", "access_token", ""))
	refresh_token = str(cfg.get_value("supabase", "refresh_token", ""))
	user_id = str(cfg.get_value("supabase", "user_id", ""))
	user_email = str(cfg.get_value("supabase", "email", ""))
	user_provider = str(cfg.get_value("supabase", "provider", ""))

func _generar_pkce_verifier() -> String:
	var bytes := Crypto.new().generate_random_bytes(32)
	return _base64url(bytes)

func _generar_pkce_challenge(verifier: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(verifier.to_utf8_buffer())
	var digest := ctx.finish()
	return _base64url(digest)

func _base64url(bytes: PackedByteArray) -> String:
	var b64 := Marshalls.raw_to_base64(bytes)
	return b64.replace("+", "-").replace("/", "_").replace("=", "")

func _extraer_parametro_url(url_o_ruta: String, clave: String) -> String:
	var idx_q := url_o_ruta.find("?")
	var idx_h := url_o_ruta.find("#")
	var query := ""
	if idx_q != -1:
		if idx_h > idx_q:
			query = url_o_ruta.substr(idx_q + 1, idx_h - idx_q - 1)
		else:
			query = url_o_ruta.substr(idx_q + 1)
	elif idx_h != -1:
		query = url_o_ruta.substr(idx_h + 1)
	if query.is_empty():
		return ""
	for par in query.split("&"):
		var kv := par.split("=", true, 1)
		if kv.size() == 2 and kv[0] == clave:
			return kv[1].uri_decode()
	return ""


# ── Sistema de Amigos y Búsqueda de Jugadores (Supabase REST) ────────────────

func _es_uuid_valido(texto: String) -> bool:
	var s := texto.strip_edges()
	if s.length() != 36:
		return false
	return s[8] == "-" and s[13] == "-" and s[18] == "-" and s[23] == "-"


func buscar_jugadores(consulta: String) -> void:
	var q := consulta.strip_edges()
	if q.is_empty():
		busqueda_jugadores_completada.emit([], true)
		return

	var filtro := ""
	if _es_uuid_valido(q):
		filtro = "id=eq.%s" % q.uri_encode()
	else:
		var q_limpio := q.replace("*", "").replace("(", "").replace(")", "").replace(",", "")
		if q_limpio.is_empty():
			busqueda_jugadores_completada.emit([], true)
			return
		filtro = "nombre=ilike.*%s*" % q_limpio.uri_encode()

	var url := "%s/rest/v1/perfiles?%s&select=id,nombre,nivel,discord_usuario,proveedor,avatar_url,actualizado_en&limit=25" % [SUPABASE_URL, filtro]
	var bearer := access_token if esta_autenticado() else SUPABASE_KEY
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + bearer
	]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		if status < 200 or status >= 300:
			busqueda_jugadores_completada.emit([], false)
			return
		var json = JSON.parse_string(resp_body.get_string_from_utf8())
		if json is Array:
			busqueda_jugadores_completada.emit(json, true)
		else:
			busqueda_jugadores_completada.emit([], false)
	)
	if http.request(url, headers, HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		busqueda_jugadores_completada.emit([], false)


func obtener_amigos_y_solicitudes() -> void:
	if not esta_autenticado() or user_id.is_empty():
		amigos_actualizados.emit([], [], [], false)
		return

	var uid_enc := user_id.uri_encode()
	var url := "%s/rest/v1/amigos?or=(usuario_id.eq.%s,amigo_id.eq.%s)&select=id,usuario_id,amigo_id,estado,creado_en&order=creado_en.desc&limit=100" % [
		SUPABASE_URL, uid_enc, uid_enc
	]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token
	]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		if status == 401 and not refresh_token.is_empty():
			refrescar_sesion()
			amigos_actualizados.emit([], [], [], false)
			return
		if status < 200 or status >= 300:
			amigos_actualizados.emit([], [], [], false)
			return
		var rows = JSON.parse_string(resp_body.get_string_from_utf8())
		if not (rows is Array):
			amigos_actualizados.emit([], [], [], false)
			return
		_enriquecer_lista_amigos(rows)
	)
	if http.request(url, headers, HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		amigos_actualizados.emit([], [], [], false)


func _enriquecer_lista_amigos(rows: Array) -> void:
	var ids_otros: Array[String] = []
	for r in rows:
		if not (r is Dictionary):
			continue
		var u1 := str(r.get("usuario_id", ""))
		var u2 := str(r.get("amigo_id", ""))
		var otro := u2 if u1 == user_id else u1
		if not otro.is_empty() and not ids_otros.has(otro):
			ids_otros.append(otro)

	if ids_otros.is_empty():
		amigos_actualizados.emit([], [], [], true)
		return

	var lista_in := ",".join(ids_otros)
	var url := "%s/rest/v1/perfiles?id=in.(%s)&select=id,nombre,nivel,discord_usuario,proveedor,avatar_url,actualizado_en" % [
		SUPABASE_URL, lista_in.uri_encode()
	]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token
	]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		var perfiles_map: Dictionary = {}
		if status >= 200 and status < 300:
			var json = JSON.parse_string(resp_body.get_string_from_utf8())
			if json is Array:
				for p in json:
					if p is Dictionary and p.has("id"):
						perfiles_map[str(p["id"])] = p

		var amigos: Array = []
		var recibidas: Array = []
		var enviadas: Array = []

		for r in rows:
			if not (r is Dictionary):
				continue
			var reg_id := str(r.get("id", ""))
			var u1 := str(r.get("usuario_id", ""))
			var u2 := str(r.get("amigo_id", ""))
			var estado := str(r.get("estado", "pendiente"))
			var otro_id := u2 if u1 == user_id else u1
			var perfil: Dictionary = perfiles_map.get(otro_id, {})
			var entry := {
				"registro_id": reg_id,
				"id": otro_id,
				"nombre": str(perfil.get("nombre", "Conductor")).strip_edges(),
				"nivel": int(perfil.get("nivel", 0)),
				"discord": str(perfil.get("discord_usuario", "")).strip_edges(),
				"provider": str(perfil.get("proveedor", "")).strip_edges(),
				"avatar_url": str(perfil.get("avatar_url", "")).strip_edges(),
				"estado": estado,
				"es_saliente": (u1 == user_id)
			}
			if entry["nombre"].is_empty():
				entry["nombre"] = "Conductor"
			if estado == "aceptado":
				amigos.append(entry)
			elif u2 == user_id:
				recibidas.append(entry)
			else:
				enviadas.append(entry)

		amigos_actualizados.emit(amigos, recibidas, enviadas, true)
	)
	if http.request(url, headers, HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		amigos_actualizados.emit([], [], [], false)


func enviar_solicitud_amistad(amigo_id: String) -> void:
	var target_id := amigo_id.strip_edges()
	if not esta_autenticado() or user_id.is_empty():
		solicitud_amistad_resultado.emit(false, "Inicia sesión para agregar amigos.", target_id)
		return
	if target_id.is_empty() or target_id == user_id or not _es_uuid_valido(target_id):
		solicitud_amistad_resultado.emit(false, "ID de jugador inválido.", target_id)
		return

	var url := "%s/rest/v1/amigos" % SUPABASE_URL
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token,
		"Content-Type: application/json",
		"Prefer: return=minimal"
	]
	var payload := {
		"usuario_id": user_id,
		"amigo_id": target_id,
		"estado": "pendiente"
	}
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		if status >= 200 and status < 300:
			solicitud_amistad_resultado.emit(true, "Solicitud de amistad enviada.", target_id)
			obtener_amigos_y_solicitudes()
		elif status == 409:
			solicitud_amistad_resultado.emit(false, "Ya existe una solicitud o amistad con este jugador.", target_id)
		else:
			var err_txt := resp_body.get_string_from_utf8()
			solicitud_amistad_resultado.emit(false, "No se pudo enviar la solicitud (%d)." % status, target_id)
			if not err_txt.is_empty():
				print("[SupabaseManager] Error solicitud amistad: ", err_txt)
	)
	if http.request(url, headers, HTTPClient.METHOD_POST, JSON.stringify(payload)) != OK:
		http.queue_free()
		solicitud_amistad_resultado.emit(false, "Error de red al enviar solicitud.", target_id)


func aceptar_solicitud_amistad(registro_id: String, amigo_id: String) -> void:
	if not esta_autenticado() or registro_id.is_empty():
		solicitud_respondida.emit(false, "aceptar", amigo_id)
		return
	var url := "%s/rest/v1/amigos?id=eq.%s" % [SUPABASE_URL, registro_id.uri_encode()]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token,
		"Content-Type: application/json",
		"Prefer: return=minimal"
	]
	var payload := {"estado": "aceptado"}
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, _resp_body: PackedByteArray):
		http.queue_free()
		var ok := status >= 200 and status < 300
		solicitud_respondida.emit(ok, "aceptar", amigo_id)
		if ok:
			obtener_amigos_y_solicitudes()
	)
	if http.request(url, headers, HTTPClient.METHOD_PATCH, JSON.stringify(payload)) != OK:
		http.queue_free()
		solicitud_respondida.emit(false, "aceptar", amigo_id)


func rechazar_o_eliminar_amistad(registro_id: String, amigo_id: String) -> void:
	if not esta_autenticado() or registro_id.is_empty():
		solicitud_respondida.emit(false, "eliminar", amigo_id)
		return
	var url := "%s/rest/v1/amigos?id=eq.%s" % [SUPABASE_URL, registro_id.uri_encode()]
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + access_token
	]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, _resp_body: PackedByteArray):
		http.queue_free()
		var ok := status >= 200 and status < 300
		solicitud_respondida.emit(ok, "eliminar", amigo_id)
		if ok:
			obtener_amigos_y_solicitudes()
	)
	if http.request(url, headers, HTTPClient.METHOD_DELETE) != OK:
		http.queue_free()
		solicitud_respondida.emit(false, "eliminar", amigo_id)


func consultar_nombre_verificado_por_id(uid: String, callback: Callable) -> void:
	var uid_limpio := uid.strip_edges()
	if uid_limpio.is_empty():
		if callback.is_valid():
			callback.call("", false)
		return
	var url := "%s/rest/v1/perfiles?id=eq.%s&select=id,nombre,discord_usuario&limit=1" % [
		SUPABASE_URL,
		uid_limpio.uri_encode()
	]
	var bearer := access_token if esta_autenticado() else SUPABASE_KEY
	var headers := [
		"apikey: " + SUPABASE_KEY,
		"Authorization: Bearer " + bearer
	]
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_res: int, status: int, _hdrs: PackedStringArray, resp_body: PackedByteArray):
		http.queue_free()
		if status >= 200 and status < 300:
			var parsed = JSON.parse_string(resp_body.get_string_from_utf8())
			if parsed is Array and (parsed as Array).size() > 0:
				var fila = (parsed as Array)[0]
				if fila is Dictionary:
					var nom := str((fila as Dictionary).get("nombre", "")).strip_edges()
					if nom.is_empty():
						nom = str((fila as Dictionary).get("discord_usuario", "")).strip_edges()
					if not nom.is_empty():
						if callback.is_valid():
							callback.call(nom, true)
						return
		if callback.is_valid():
			callback.call("", false)
	)
	if http.request(url, headers, HTTPClient.METHOD_GET) != OK:
		http.queue_free()
		if callback.is_valid():
			callback.call("", false)
