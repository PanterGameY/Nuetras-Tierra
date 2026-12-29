extends CanvasLayer

# --- REFERENCIAS A NODOS (% UNIQUE NAMES) ---
@onready var panel_login: PanelContainer = get_node_or_null("%PanelLogin")
@onready var panel_registro: PanelContainer = get_node_or_null("%PanelRegistro")
@onready var panel_nombre_usuario: PanelContainer = get_node_or_null("%PanelNombreUsuario")
@onready var loading_overlay: ColorRect = get_node_or_null("%LoadingOverlay")

# Labels de Error
@onready var label_error_login: Label = get_node_or_null("%LabelError")
@onready var label_error_reg: Label = get_node_or_null("%LabelErrorReg")
@onready var label_error_nombre: Label = get_node_or_null("%LabelErrorNombre")

# Inputs de Texto
@onready var input_email_login: LineEdit = get_node_or_null("%InputEmail")
@onready var input_pass_login: LineEdit = get_node_or_null("%InputPassword")
@onready var input_nombre_final: LineEdit = get_node_or_null("%InputNombre")
@onready var btn_invitado: Button = get_node_or_null("%BtnInvitado")

# Variables temporales para la sesión
var id_temp = ""
var _pending_auth_request_id: int = 0
var _pending_profile_fetch_uid: String = ""
var _pending_profile_name: String = ""
var _pending_firestore_get_kind: String = ""
var _show_firestore_feedback: bool = false
const FONT := preload("res://recursos/fonts/Moderniz.otf")
const DEBUG := true

# Nombre oficial del Singleton nativo del nuevo plugin
const PLUGIN_NAME = "GodotFirebaseAndroid"
const LOGIN_MUSIC_PATH := "res://recursos/Musica/Puya-vallenata.mp3"
var _audio_player: AudioStreamPlayer = null
var _login_music_playing: bool = false

func _ready() -> void:
	_aplicar_diseno_visual()
	
	# Esperamos un frame para garantizar que el motor registre los Singletons nativos de Android
	await get_tree().process_frame
	var firebase_root = get_node_or_null("/root/Firebase")
	# Intentamos conectar con el backend: preferimos el autoload `Firebase`,
	# si no existe usamos el singleton nativo `GodotFirebaseAndroid`.
	if firebase_root:
		var fb = firebase_root
		# Señales del módulo Auth
		if fb.auth and fb.auth.has_signal("auth_success") and not fb.auth.auth_success.is_connected(_on_auth_success):
			fb.auth.auth_success.connect(_on_auth_success)
		if fb.auth and fb.auth.has_signal("auth_failure") and not fb.auth.auth_failure.is_connected(_on_auth_failed):
			fb.auth.auth_failure.connect(_on_auth_failed)
		# Señales del módulo Firestore (nombres del wrapper)
		if fb.firestore and fb.firestore.has_signal("write_task_completed") and not fb.firestore.write_task_completed.is_connected(_on_test_document_written):
			fb.firestore.write_task_completed.connect(_on_test_document_written)
		if fb.firestore and fb.firestore.has_signal("get_task_completed") and not fb.firestore.get_task_completed.is_connected(_on_firestore_document_loaded):
			fb.firestore.get_task_completed.connect(_on_firestore_document_loaded)
		
		if fb.auth and fb.auth.has_method("is_signed_in"):
			print("LoginScreen: Usuario ya logueado al iniciar:", fb.auth.is_signed_in())
		
		if DEBUG: print("LoginScreen: Enlazado con éxito al autoload Firebase.")
	elif Engine.has_singleton(PLUGIN_NAME):
		var firebase = Engine.get_singleton(PLUGIN_NAME)
		# Conexión directa y segura de señales de Autenticación (plugin nativo)
		if firebase.has_signal("auth_success") and not firebase.auth_success.is_connected(_on_auth_success):
			firebase.auth_success.connect(_on_auth_success)
		if firebase.has_signal("auth_failure") and not firebase.auth_failure.is_connected(_on_auth_failed):
			firebase.auth_failure.connect(_on_auth_failed)
		# Señales del plugin nativo (nombres anteriores/compatibilidad)
		if firebase.has_signal("document_written") and not firebase.document_written.is_connected(_on_test_document_written):
			firebase.document_written.connect(_on_test_document_written)
		if firebase.has_signal("document_write_failed") and not firebase.document_write_failed.is_connected(_on_test_document_failed):
			firebase.document_write_failed.connect(_on_test_document_failed)
		if DEBUG: print("LoginScreen: Enlazado con éxito al plugin nativo GodotFirebaseAndroid.")
	else:
		if DEBUG: print("LoginScreen ADVERTENCIA: Plugin nativo no detectado (Comportamiento normal en PC).")

	# Conectar Supabase Auth (Google y Discord OAuth + auto-login)
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb:
		if sb.has_signal("auth_exito") and not sb.auth_exito.is_connected(_on_supabase_auth_exito):
			sb.auth_exito.connect(_on_supabase_auth_exito)
		if sb.has_signal("auth_error") and not sb.auth_error.is_connected(_on_supabase_auth_error):
			sb.auth_error.connect(_on_supabase_auth_error)
		if sb.has_signal("sesion_refrescada") and not sb.sesion_refrescada.is_connected(_on_supabase_sesion_refrescada):
			sb.sesion_refrescada.connect(_on_supabase_sesion_refrescada)

	var btn_cancelar := get_node_or_null("%BtnCancelarOAuth")
	if btn_cancelar and not btn_cancelar.pressed.is_connected(_on_cancelar_oauth_pressed):
		btn_cancelar.pressed.connect(_on_cancelar_oauth_pressed)

	# Conectar botones de la interfaz (comprobando existencia para evitar null)
	var _btn = null

	_btn = get_node_or_null("%BtnGoogle")
	if _btn:
		_btn.pressed.connect(_on_google_pressed)
		_crear_boton_discord_login(_btn)
	elif DEBUG:
		print("LoginScreen: BtnGoogle no encontrado en la escena.")

	_btn = get_node_or_null("%BtnIngresar")
	if _btn:
		_btn.pressed.connect(_on_ingresar_pressed)

	_btn = get_node_or_null("%BtnInvitado")
	if _btn:
		_btn.visible = false

	_btn = get_node_or_null("%BtnRegistrar")
	if _btn:
		_btn.pressed.connect(_on_registrar_pressed)

	_btn = get_node_or_null("%BtnTestGuardar")
	if _btn:
		_btn.visible = false

	_btn = get_node_or_null("%BtnConfirmar")
	if _btn:
		_btn.pressed.connect(_on_confirmar_nombre_pressed)

	# Precargar escena de carga y menú principal en segundo plano desde que abre Login
	for ruta_inicio in [
		"res://interfaz/sistema/escena_carga.tscn",
		"res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
	]:
		if ResourceLoader.exists(ruta_inicio):
			var st_ini := ResourceLoader.load_threaded_get_status(ruta_inicio)
			if st_ini == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or st_ini == ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_request(ruta_inicio)

	if sb and sb.esta_autenticado() and not sb.sesion_cerrada_manualmente:
		var nombre_guardado := "Conductor"
		var du := get_node_or_null("/root/DatosUsuario")
		if du and not str(du.nombre_usuario).strip_edges().is_empty():
			nombre_guardado = str(du.nombre_usuario).strip_edges()
		_show_loading(true, "Reconectando sesion de " + nombre_guardado + "...")
		sb.call_deferred("refrescar_sesion")

	_btn = get_node_or_null("%BtnVolverLogin")
	if _btn:
		_btn.pressed.connect(_reset_ui)

	_btn = get_node_or_null("%BtnCerrar")
	if _btn:
		_btn.pressed.connect(func(): get_tree().quit())

	_btn = get_node_or_null("%BtnConfig")
	if _btn:
		_btn.pressed.connect(func():
			if has_node("/root/SettingsManager"):
				get_node("/root/SettingsManager").change_to_settings()
			else:
				get_tree().change_scene_to_file("res://interfaz/pantallas/configuraciones/configuraciones.tscn")
		)

	# Redes Sociales - Login
	_conectar_red_social("%Youtube", "https://www.youtube.com/@PanterStudioGameDev")
	_conectar_red_social("%Facebook", "https://www.facebook.com/profile.php?id=61573824572822")
	_conectar_red_social("%Instagram", "https://www.instagram.com/panterstudio_gamedev/")
	_conectar_red_social("%Tiktok", "https://www.tiktok.com/@panterstudiogamedev")
	_conectar_red_social("%X", "https://x.com/PanterStudio")
	_conectar_red_social("%Whatsapp", "https://www.whatsapp.com/channel/0029Vb7E2oX2ZjCkY2rz5K20")
	_conectar_red_social("%Discord", "https://discord.gg/8xqXfR54EW")

	_crear_barra_legal_login()

	_reset_ui()

	# Iniciar música de fondo para la pantalla de login (si existe)
	_start_login_music()

# --- VERIFICADOR DEL BACKEND NATIVO ---

func _get_firebase_backend() -> Object:
	# Devuelve primero el autoload `Firebase` (wrapper GDScript con módulos),
	# si no existe devuelve el singleton nativo `GodotFirebaseAndroid`.
	var firebase_root = get_node_or_null("/root/Firebase")
	if firebase_root:
		return firebase_root
	if Engine.has_singleton(PLUGIN_NAME):
		return Engine.get_singleton(PLUGIN_NAME)
	return null

func _ensure_backend_available(action_name: String) -> bool:
	if _get_firebase_backend():
		return true
	_show_loading(false)
	_mostrar_error(label_error_login, "Firebase no está disponible en PC. Exporta el APK para probar %s." % action_name)
	return false

# --- MANEJO DE TIMEOUTS ---

func _start_auth_timeout(action_name: String, seconds: float = 12.0) -> void:
	_pending_auth_request_id += 1
	var request_id: int = _pending_auth_request_id
	_watch_auth_timeout(request_id, action_name, seconds)

func _clear_auth_timeout() -> void:
	_pending_auth_request_id += 1

func _watch_auth_timeout(request_id: int, action_name: String, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	if request_id != _pending_auth_request_id: return
	_pending_auth_request_id += 1
	_show_loading(false)
	_mostrar_error(label_error_login, "El servidor no respondió al %s." % action_name)

func _first_non_empty_value(candidates: Array) -> String:
	for candidate in candidates:
		var text: String = str(candidate).strip_edges()
		if text != "" and text.to_lower() != "null":
			return text
	return ""

func _merge_auth_dictionary(normalized: Dictionary, source: Dictionary) -> void:
	if str(normalized.get("uid", "")).strip_edges() == "":
		normalized["uid"] = _first_non_empty_value([
			source.get("uid", ""),
			source.get("user_id", ""),
			source.get("id", ""),
			source.get("localId", ""),
		])
	if str(normalized.get("email", "")).strip_edges() == "":
		normalized["email"] = _first_non_empty_value([
			source.get("email", ""),
			source.get("mail", ""),
		])
	if str(normalized.get("name", "")).strip_edges() == "" or str(normalized.get("name", "")) == "Conductor":
		normalized["name"] = _first_non_empty_value([
			source.get("name", ""),
			source.get("display_name", ""),
			source.get("displayName", ""),
			source.get("full_name", ""),
			source.get("username", ""),
		])

	var metadata = source.get("user_metadata", source.get("metadata", {}))
	if typeof(metadata) == TYPE_DICTIONARY:
		if str(normalized.get("name", "")).strip_edges() == "" or str(normalized.get("name", "")) == "Conductor":
			normalized["name"] = _first_non_empty_value([
				metadata.get("full_name", ""),
				metadata.get("name", ""),
				metadata.get("display_name", ""),
				metadata.get("displayName", ""),
			])
		if str(normalized.get("email", "")).strip_edges() == "":
			normalized["email"] = _first_non_empty_value([metadata.get("email", "")])

	var provider_data = source.get("providerData", source.get("provider_data", []))
	if typeof(provider_data) == TYPE_ARRAY:
		for entry in provider_data:
			if typeof(entry) == TYPE_DICTIONARY:
				_merge_auth_dictionary(normalized, entry)

	var nested_user = source.get("user", null)
	if typeof(nested_user) == TYPE_DICTIONARY:
		_merge_auth_dictionary(normalized, nested_user)

# --- NORMALIZADOR DE USUARIO MIGRADO ---

func _normalize_auth_user(user_data) -> Dictionary:
	var normalized: Dictionary = {
		"uid": "",
		"name": "Conductor",
		"email": "",
	}
	if user_data == null: return normalized

	if typeof(user_data) == TYPE_DICTIONARY:
		_merge_auth_dictionary(normalized, user_data)
		if str(normalized.get("name", "")).strip_edges() == "":
			normalized["name"] = "Conductor"
		return normalized
		
	if typeof(user_data) == TYPE_OBJECT:
		if user_data.has_method("get_uid"): normalized["uid"] = str(user_data.get_uid())
		elif user_data.has_method("get_user_id"): normalized["uid"] = str(user_data.get_user_id())
		
		var obj_name = ""
		if user_data.has_method("get_name"): obj_name = str(user_data.get_name())
		elif user_data.has_method("get_display_name"): obj_name = str(user_data.get_display_name())
		elif user_data.has_method("get_display_name_google"): obj_name = str(user_data.get_display_name_google())
		
		if obj_name != "":
			normalized["name"] = obj_name
		
		if user_data.has_method("get_email"): normalized["email"] = str(user_data.get_email())

	return normalized

# --- ACCIONES DE BOTONES ---

func _crear_boton_discord_login(btn_google: Button) -> void:
	var padre := btn_google.get_parent()
	if not padre or padre.get_node_or_null("BtnDiscordLogin"):
		return
	var btn_disc := Button.new()
	btn_disc.name = "BtnDiscordLogin"
	btn_disc.text = "CONTINUAR CON DISCORD"
	btn_disc.custom_minimum_size = Vector2(0, 88)
	btn_disc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_disc.focus_mode = Control.FOCUS_NONE
	btn_disc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ruta_ico_disc := "res://recursos/redes sociales/Discord.png"
	if ResourceLoader.exists(ruta_ico_disc):
		btn_disc.icon = load(ruta_ico_disc) as Texture2D
		btn_disc.expand_icon = true
		btn_disc.add_theme_constant_override("icon_max_width", 40)
		btn_disc.add_theme_constant_override("h_separation", 20)
	if FONT:
		btn_disc.add_theme_font_override("font", FONT)
	btn_disc.add_theme_font_size_override("font_size", 24)
	btn_disc.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	btn_disc.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))

	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.345, 0.396, 0.949, 1.0) # Discord Blurple oficial
	sb_norm.set_corner_radius_all(14)
	sb_norm.content_margin_left = 28
	sb_norm.content_margin_right = 28
	sb_norm.content_margin_top = 16
	sb_norm.content_margin_bottom = 16
	sb_norm.shadow_size = 10
	sb_norm.shadow_offset = Vector2(0, 4)
	sb_norm.shadow_color = Color(0.18, 0.22, 0.65, 0.38)
	btn_disc.add_theme_stylebox_override("normal", sb_norm)

	var sb_hov := sb_norm.duplicate() as StyleBoxFlat
	sb_hov.bg_color = Color(0.41, 0.46, 1.0, 1.0)
	sb_hov.set_border_width_all(2)
	sb_hov.border_color = Color(0.88, 0.68, 0.28, 0.92)
	btn_disc.add_theme_stylebox_override("hover", sb_hov)

	var sb_prs := sb_norm.duplicate() as StyleBoxFlat
	sb_prs.bg_color = Color(0.28, 0.33, 0.80, 1.0)
	sb_prs.content_margin_top = 18
	sb_prs.content_margin_bottom = 14
	btn_disc.add_theme_stylebox_override("pressed", sb_prs)

	btn_disc.mouse_entered.connect(func():
		btn_disc.pivot_offset = btn_disc.size * 0.5
		create_tween().tween_property(btn_disc, "scale", Vector2(1.02, 1.02), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn_disc.mouse_exited.connect(func():
		btn_disc.pivot_offset = btn_disc.size * 0.5
		create_tween().tween_property(btn_disc, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)

	btn_disc.pressed.connect(_on_discord_pressed)
	padre.add_child(btn_disc)
	padre.move_child(btn_disc, btn_google.get_index() + 1)

func _on_discord_pressed() -> void:
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("iniciar_sesion_oauth"):
		_show_loading(true, "Abriendo Discord en el navegador...")
		_start_auth_timeout("inicio de sesión con Discord", 180.0)
		sb.iniciar_sesion_oauth("discord")
	else:
		_mostrar_error(label_error_login, "SupabaseManager no está disponible.")

func _es_nombre_generico(n: String) -> bool:
	var limpio := n.strip_edges().to_upper()
	return limpio.is_empty() or limpio == "CONDUCTOR" or limpio == "INVITADO" or limpio == "INVITADO_PRUEBA"

func _resolver_nombre_cuenta(nombre_oauth: String) -> String:
	var candidato_oauth := nombre_oauth.strip_edges()
	var candidato_du := ""
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		candidato_du = str(du.nombre_usuario).strip_edges()
	if not _es_nombre_generico(candidato_oauth):
		# Si Supabase ya sincronizo un nombre real distinto, priorizarlo
		if not _es_nombre_generico(candidato_du):
			return candidato_du
		return candidato_oauth
	if not _es_nombre_generico(candidato_du):
		return candidato_du
	if not candidato_oauth.is_empty():
		return candidato_oauth
	return "Conductor"

func _on_supabase_auth_exito(usuario: Dictionary) -> void:
	_clear_auth_timeout()
	_show_loading(false)
	var final_name := _resolver_nombre_cuenta(str(usuario.get("nombre", "")))
	id_temp = str(usuario.get("id", ""))
	_pending_profile_fetch_uid = ""
	_pending_profile_name = ""
	_pending_firestore_get_kind = ""
	print("[LoginScreen] Supabase auth_exito -> iniciando verificación visual:", final_name, " provider:", usuario.get("provider", ""))
	_mostrar_secuencia_verificacion(final_name, str(usuario.get("provider", "")))

func _mostrar_secuencia_verificacion(nombre_pj: String, provider: String) -> void:
	# Precargar en segundo plano la pantalla de carga y el menu principal mientras se analiza la cuenta
	for ruta_pre in [
		"res://interfaz/sistema/escena_carga.tscn",
		"res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
	]:
		if ResourceLoader.exists(ruta_pre):
			var st := ResourceLoader.load_threaded_get_status(ruta_pre)
			if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or st == ResourceLoader.THREAD_LOAD_FAILED:
				ResourceLoader.load_threaded_request(ruta_pre)

	var existente := get_node_or_null("PanelVerificacion")
	if existente:
		existente.queue_free()

	if panel_login:
		panel_login.visible = false

	var prov_key := provider.to_lower().strip_edges()
	var prov_txt := provider.to_upper().strip_edges() if not provider.strip_edges().is_empty() else "OAUTH"

	# Backdrop oscuro completo + CenterContainer para centrado perfecto
	var overlay := ColorRect.new()
	overlay.name = "PanelVerificacion"
	overlay.color = Color(0.02, 0.03, 0.04, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	# Tarjeta principal mas grande y suave (sin bordes duros marcados)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1180, 0)
	var sb_card := StyleBoxFlat.new()
	sb_card.bg_color = Color(0.055, 0.065, 0.085, 0.94)
	sb_card.set_border_width_all(0)
	sb_card.set_corner_radius_all(28)
	sb_card.shadow_color = Color(0, 0, 0, 0.62)
	sb_card.shadow_size = 48
	sb_card.shadow_offset = Vector2(0, 18)
	sb_card.content_margin_left = 72
	sb_card.content_margin_right = 72
	sb_card.content_margin_top = 48
	sb_card.content_margin_bottom = 54
	card.add_theme_stylebox_override("panel", sb_card)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 28)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	# --- HEADER: Proveedor con icono SVG + ID Badge (relleno suave sin borde duro) ---
	var hbox_top := HBoxContainer.new()
	hbox_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_top.add_theme_constant_override("separation", 12)
	hbox_top.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(hbox_top)

	var prov_pill := PanelContainer.new()
	var sb_prov := StyleBoxFlat.new()
	sb_prov.bg_color = Color(1.0, 1.0, 1.0, 0.06)
	sb_prov.set_border_width_all(0)
	sb_prov.set_corner_radius_all(22)
	sb_prov.content_margin_left = 18
	sb_prov.content_margin_right = 22
	sb_prov.content_margin_top = 10
	sb_prov.content_margin_bottom = 10
	prov_pill.add_theme_stylebox_override("panel", sb_prov)
	hbox_top.add_child(prov_pill)

	var prov_row := HBoxContainer.new()
	prov_row.add_theme_constant_override("separation", 12)
	prov_pill.add_child(prov_row)

	var prov_ico := TextureRect.new()
	prov_ico.custom_minimum_size = Vector2(22, 22)
	prov_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prov_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prov_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ruta_prov_svg := "res://recursos/redes sociales/svg/discord.svg" if prov_key == "discord" else ""
	if not ruta_prov_svg.is_empty() and FileAccess.file_exists(ruta_prov_svg):
		var svg_s := FileAccess.get_file_as_string(ruta_prov_svg)
		var im := Image.new()
		if im.load_svg_from_string(svg_s, 3.0) == OK:
			prov_ico.texture = ImageTexture.create_from_image(im)
	elif prov_key == "google" and ResourceLoader.exists("res://interfaz/pantallas/menu_principal/imagenes/Google__G__logo.svg.webp"):
		prov_ico.texture = load("res://interfaz/pantallas/menu_principal/imagenes/Google__G__logo.svg.webp") as Texture2D
	if prov_ico.texture != null:
		prov_row.add_child(prov_ico)

	var prov_dot := Panel.new()
	prov_dot.custom_minimum_size = Vector2(10, 10)
	prov_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_pdot := StyleBoxFlat.new()
	sb_pdot.bg_color = Color(0.88, 0.68, 0.28, 1.0)
	sb_pdot.set_corner_radius_all(5)
	prov_dot.add_theme_stylebox_override("panel", sb_pdot)
	prov_row.add_child(prov_dot)

	var lbl_prov := Label.new()
	lbl_prov.text = "VERIFICANDO IDENTIDAD"
	if FONT: lbl_prov.add_theme_font_override("font", FONT)
	lbl_prov.add_theme_font_size_override("font_size", 15)
	lbl_prov.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94, 0.90))
	prov_row.add_child(lbl_prov)

	var spacer_top := Control.new()
	spacer_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox_top.add_child(spacer_top)

	var badge_id := PanelContainer.new()
	badge_id.visible = false
	var sb_id := StyleBoxFlat.new()
	sb_id.bg_color = Color(0.88, 0.68, 0.28, 0.16)
	sb_id.set_border_width_all(0)
	sb_id.set_corner_radius_all(22)
	sb_id.content_margin_left = 20
	sb_id.content_margin_right = 20
	sb_id.content_margin_top = 10
	sb_id.content_margin_bottom = 10
	badge_id.add_theme_stylebox_override("panel", sb_id)
	hbox_top.add_child(badge_id)

	var lbl_id_badge := Label.new()
	lbl_id_badge.text = "ID #001"
	if FONT: lbl_id_badge.add_theme_font_override("font", FONT)
	lbl_id_badge.add_theme_font_size_override("font_size", 16)
	lbl_id_badge.add_theme_color_override("font_color", Color(0.96, 0.81, 0.44, 1.0))
	badge_id.add_child(lbl_id_badge)

	# --- AVATAR CIRCULAR DEL USUARIO (Discord/Google) + HALO SUAVE + CHULO ---
	var ring_wrap := Control.new()
	ring_wrap.custom_minimum_size = Vector2(248, 248)
	ring_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(ring_wrap)

	var ring_outer := Panel.new()
	ring_outer.custom_minimum_size = Vector2(248, 248)
	ring_outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb_outer := StyleBoxFlat.new()
	sb_outer.bg_color = Color(0.88, 0.68, 0.28, 0.14)
	sb_outer.set_border_width_all(0)
	sb_outer.set_corner_radius_all(124)
	sb_outer.shadow_size = 28
	sb_outer.shadow_color = Color(0.88, 0.68, 0.28, 0.24)
	ring_outer.add_theme_stylebox_override("panel", sb_outer)
	ring_wrap.add_child(ring_outer)

	# Circulo con clip para el avatar real
	var badge := Panel.new()
	badge.custom_minimum_size = Vector2(220, 220)
	badge.position = Vector2(14, 14)
	badge.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var sb_badge := StyleBoxFlat.new()
	sb_badge.bg_color = Color(0.11, 0.12, 0.15, 0.98)
	sb_badge.set_border_width_all(0)
	sb_badge.set_corner_radius_all(110)
	badge.add_theme_stylebox_override("panel", sb_badge)
	ring_wrap.add_child(badge)

	var avatar_rect := TextureRect.new()
	avatar_rect.name = "AvatarUsuarioRect"
	avatar_rect.visible = false
	avatar_rect.modulate.a = 0.0
	avatar_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	badge.add_child(avatar_rect)

	var center_ico := CenterContainer.new()
	center_ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge.add_child(center_ico)

	var lbl_icon := Label.new()
	lbl_icon.text = "..."
	lbl_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if FONT: lbl_icon.add_theme_font_override("font", FONT)
	lbl_icon.add_theme_font_size_override("font_size", 52)
	lbl_icon.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	center_ico.add_child(lbl_icon)

	var check_ico := TextureRect.new()
	check_ico.visible = false
	check_ico.custom_minimum_size = Vector2(82, 82)
	check_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	check_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var check_svg := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#4DF08C' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'><polyline points='20 6 9 17 4 12'/></svg>"
	var img_chk := Image.new()
	if img_chk.load_svg_from_string(check_svg, 4.0) == OK:
		check_ico.texture = ImageTexture.create_from_image(img_chk)
	center_ico.add_child(check_ico)

	# Mini insignia verde flotante abajo-derecha del avatar cuando se verifica
	var verified_dot := Panel.new()
	verified_dot.visible = false
	verified_dot.custom_minimum_size = Vector2(58, 58)
	verified_dot.position = Vector2(182, 182)
	var sb_vdot := StyleBoxFlat.new()
	sb_vdot.bg_color = Color(0.18, 0.80, 0.44, 1.0)
	sb_vdot.set_border_width_all(4)
	sb_vdot.border_color = Color(0.055, 0.065, 0.085, 1.0)
	sb_vdot.set_corner_radius_all(29)
	sb_vdot.shadow_size = 10
	sb_vdot.shadow_color = Color(0.18, 0.80, 0.44, 0.45)
	verified_dot.add_theme_stylebox_override("panel", sb_vdot)
	ring_wrap.add_child(verified_dot)

	var vdot_center := CenterContainer.new()
	vdot_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	verified_dot.add_child(vdot_center)
	var vdot_ico := TextureRect.new()
	vdot_ico.custom_minimum_size = Vector2(28, 28)
	vdot_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vdot_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var chk_white_svg := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='#FFFFFF' stroke-width='3.5' stroke-linecap='round' stroke-linejoin='round'><polyline points='20 6 9 17 4 12'/></svg>"
	var img_cw := Image.new()
	if img_cw.load_svg_from_string(chk_white_svg, 4.0) == OK:
		vdot_ico.texture = ImageTexture.create_from_image(img_cw)
	vdot_center.add_child(vdot_ico)

	# Precargar avatar en memoria, pero revelarlo solo al completar la verificacion
	var _avatar_listo: Array[bool] = [false]
	var _aplicar_avatar := func(tex: Texture2D) -> void:
		if tex and is_instance_valid(avatar_rect):
			avatar_rect.texture = tex
			if _avatar_listo[0]:
				lbl_icon.visible = false
				check_ico.visible = false
				avatar_rect.visible = true
				avatar_rect.modulate.a = 1.0
				verified_dot.visible = true
	var du_ini := get_node_or_null("/root/DatosUsuario")
	if du_ini:
		if "avatar_texture" in du_ini and du_ini.avatar_texture != null:
			_aplicar_avatar.call(du_ini.avatar_texture)
		elif FileAccess.file_exists("user://avatar_oauth.png"):
			var img_av := Image.load_from_file(ProjectSettings.globalize_path("user://avatar_oauth.png"))
			if img_av and not img_av.is_empty():
				_aplicar_avatar.call(ImageTexture.create_from_image(img_av))
		if du_ini.has_signal("avatar_cambiada"):
			var cb := func(new_tex):
				if is_instance_valid(overlay) and new_tex is Texture2D:
					_aplicar_avatar.call(new_tex)
			du_ini.avatar_cambiada.connect(cb)

	# --- TITULO + NOMBRE + ESTADO ---
	var txt_col := VBoxContainer.new()
	txt_col.add_theme_constant_override("separation", 10)
	txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(txt_col)

	var lbl_kicker := Label.new()
	lbl_kicker.text = "SISTEMA DE CUENTA"
	lbl_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if FONT: lbl_kicker.add_theme_font_override("font", FONT)
	lbl_kicker.add_theme_font_size_override("font_size", 16)
	lbl_kicker.add_theme_color_override("font_color", Color(0.78, 0.81, 0.86, 0.62))
	txt_col.add_child(lbl_kicker)

	var lbl_estado := Label.new()
	lbl_estado.text = "ANALIZANDO PERFIL..."
	lbl_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if FONT: lbl_estado.add_theme_font_override("font", FONT)
	lbl_estado.add_theme_font_size_override("font_size", 48)
	lbl_estado.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38, 1.0))
	txt_col.add_child(lbl_estado)

	var lbl_telemetria := Label.new()
	lbl_telemetria.text = "VERIFICANDO CREDENCIALES DE ACCESO..."
	lbl_telemetria.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_telemetria.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if FONT: lbl_telemetria.add_theme_font_override("font", FONT)
	lbl_telemetria.add_theme_font_size_override("font_size", 18)
	lbl_telemetria.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88, 0.78))
	txt_col.add_child(lbl_telemetria)

	# --- BARRA DE PROGRESO FINA (se desvanece al completar) ---
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(760, 10)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	barra.show_percentage = false
	barra.max_value = 100.0
	barra.value = 0.0
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	sb_bg.set_corner_radius_all(5)
	barra.add_theme_stylebox_override("background", sb_bg)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.96)
	sb_fill.set_corner_radius_all(5)
	barra.add_theme_stylebox_override("fill", sb_fill)
	vbox.add_child(barra)

	# --- RESUMEN RAPIDO DEL CONDUCTOR (relleno suave sin bordes marcados) ---
	var stats_row := HBoxContainer.new()
	stats_row.visible = false
	stats_row.modulate.a = 0.0
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 18)
	vbox.add_child(stats_row)

	var stat_valores := []
	for st_titulo in ["PROVEEDOR", "NIVEL", "SALDO"]:
		var sc := PanelContainer.new()
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb_sc := StyleBoxFlat.new()
		sb_sc.bg_color = Color(1.0, 1.0, 1.0, 0.045)
		sb_sc.set_border_width_all(0)
		sb_sc.set_corner_radius_all(18)
		sb_sc.content_margin_left = 22
		sb_sc.content_margin_right = 22
		sb_sc.content_margin_top = 18
		sb_sc.content_margin_bottom = 18
		sc.add_theme_stylebox_override("panel", sb_sc)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 6)
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sc.add_child(sv)
		var st_lbl := Label.new()
		st_lbl.text = st_titulo
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if FONT: st_lbl.add_theme_font_override("font", FONT)
		st_lbl.add_theme_font_size_override("font_size", 13)
		st_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86, 0.56))
		sv.add_child(st_lbl)
		var st_val := Label.new()
		st_val.text = "--"
		st_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if FONT: st_val.add_theme_font_override("font", FONT)
		st_val.add_theme_font_size_override("font_size", 24)
		st_val.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 0.96))
		sv.add_child(st_val)
		stats_row.add_child(sc)
		stat_valores.append(st_val)

	# --- BOTONES FINALES ---
	var hbox_btns := HBoxContainer.new()
	hbox_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_btns.add_theme_constant_override("separation", 20)
	hbox_btns.visible = false
	hbox_btns.modulate.a = 0.0
	vbox.add_child(hbox_btns)

	var btn_continuar := Button.new()
	btn_continuar.text = "ENTRAR AL JUEGO"
	btn_continuar.custom_minimum_size = Vector2(440, 82)
	btn_continuar.focus_mode = Control.FOCUS_NONE
	btn_continuar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if FONT: btn_continuar.add_theme_font_override("font", FONT)
	btn_continuar.add_theme_font_size_override("font_size", 26)
	btn_continuar.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
	var sb_cont := StyleBoxFlat.new()
	sb_cont.bg_color = Color(0.92, 0.72, 0.30, 1.0)
	sb_cont.set_border_width_all(0)
	sb_cont.set_corner_radius_all(18)
	sb_cont.shadow_size = 18
	sb_cont.shadow_offset = Vector2(0, 6)
	sb_cont.shadow_color = Color(0.88, 0.68, 0.28, 0.30)
	btn_continuar.add_theme_stylebox_override("normal", sb_cont)
	var sb_cont_hov := sb_cont.duplicate() as StyleBoxFlat
	sb_cont_hov.bg_color = Color(0.98, 0.80, 0.40, 1.0)
	btn_continuar.add_theme_stylebox_override("hover", sb_cont_hov)
	btn_continuar.add_theme_stylebox_override("pressed", sb_cont_hov)
	btn_continuar.mouse_entered.connect(func():
		btn_continuar.pivot_offset = btn_continuar.size * 0.5
		create_tween().tween_property(btn_continuar, "scale", Vector2(1.03, 1.03), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn_continuar.mouse_exited.connect(func():
		btn_continuar.pivot_offset = btn_continuar.size * 0.5
		create_tween().tween_property(btn_continuar, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	hbox_btns.add_child(btn_continuar)

	var btn_cambiar := Button.new()
	btn_cambiar.text = "CAMBIAR CUENTA"
	btn_cambiar.custom_minimum_size = Vector2(310, 82)
	btn_cambiar.focus_mode = Control.FOCUS_NONE
	btn_cambiar.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if FONT: btn_cambiar.add_theme_font_override("font", FONT)
	btn_cambiar.add_theme_font_size_override("font_size", 20)
	btn_cambiar.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94, 0.90))
	btn_cambiar.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.88, 1.0))
	var sb_camb := StyleBoxFlat.new()
	sb_camb.bg_color = Color(1.0, 1.0, 1.0, 0.065)
	sb_camb.set_border_width_all(0)
	sb_camb.set_corner_radius_all(18)
	btn_cambiar.add_theme_stylebox_override("normal", sb_camb)
	var sb_camb_hov := sb_camb.duplicate() as StyleBoxFlat
	sb_camb_hov.bg_color = Color(0.78, 0.28, 0.26, 0.34)
	btn_cambiar.add_theme_stylebox_override("hover", sb_camb_hov)
	btn_cambiar.add_theme_stylebox_override("pressed", sb_camb_hov)
	hbox_btns.add_child(btn_cambiar)

	# Entrada animada del overlay y tarjeta
	overlay.modulate.a = 0.0
	card.scale = Vector2(0.93, 0.93)
	var tw_in := create_tween()
	tw_in.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(overlay, "modulate:a", 1.0, 0.26)
	tw_in.tween_property(card, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK)

	# Pulso suave del halo mientras analiza
	var tw_pulse := create_tween().set_loops()
	tw_pulse.tween_property(ring_outer, "modulate:a", 0.40, 0.72).set_trans(Tween.TRANS_SINE)
	tw_pulse.tween_property(ring_outer, "modulate:a", 1.0, 0.72).set_trans(Tween.TRANS_SINE)

	# Fases de analisis
	var tw_prog := create_tween()
	tw_prog.tween_property(barra, "value", 36.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_prog.finished
	if not is_instance_valid(overlay):
		return

	lbl_telemetria.text = "PERFIL ENCONTRADO (%s)  ·  CARGANDO DATOS..." % prov_txt
	var tw_prog2 := create_tween()
	tw_prog2.tween_property(barra, "value", 76.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_prog2.finished
	if not is_instance_valid(overlay):
		return

	lbl_telemetria.text = "SINCRONIZANDO IDENTIFICADOR Y PROGRESO..."
	var tw_prog3 := create_tween()
	tw_prog3.tween_property(barra, "value", 100.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_prog3.finished
	if not is_instance_valid(overlay):
		return

	# Esperar a que Supabase termine de sincronizar public.perfiles (con timeout de seguridad de 6s)
	var sb_sync := get_node_or_null("/root/SupabaseManager")
	if sb_sync and ("perfil_sincronizado" in sb_sync) and not sb_sync.perfil_sincronizado and sb_sync.has_signal("perfil_cargado"):
		var _esperando := [true]
		var _cb_sync := func(_p: Dictionary) -> void:
			_esperando[0] = false
		sb_sync.perfil_cargado.connect(_cb_sync, CONNECT_ONE_SHOT)
		var _t_ini := Time.get_ticks_msec()
		while _esperando[0] and is_instance_valid(overlay) and (Time.get_ticks_msec() - _t_ini) < 6000:
			if "perfil_sincronizado" in sb_sync and sb_sync.perfil_sincronizado:
				break
			await get_tree().process_frame
		if sb_sync.perfil_cargado.is_connected(_cb_sync):
			sb_sync.perfil_cargado.disconnect(_cb_sync)
	if not is_instance_valid(overlay):
		return

	# Leer datos reales sincronizados de DatosUsuario (Supabase -> DatosUsuario)
	var _nombre_actual := [_resolver_nombre_cuenta(nombre_pj)]
	var _refrescar_datos_perfil := func() -> void:
		if not is_instance_valid(overlay):
			return
		var nombre_sync := _resolver_nombre_cuenta(nombre_pj)
		_nombre_actual[0] = nombre_sync
		var id_mostrar := "001"
		var nivel_txt := "LVL 0"
		var dinero_txt := "$ 0"
		var du := get_node_or_null("/root/DatosUsuario")
		if du:
			if not str(du.id_usuario).strip_edges().is_empty():
				id_mostrar = str(du.id_usuario).strip_edges()
			if "avatar_texture" in du and du.avatar_texture != null:
				_aplicar_avatar.call(du.avatar_texture)
			if "nivel" in du:
				nivel_txt = "LVL %d" % int(du.nivel)
			if "dinero" in du:
				var m_val := int(du.dinero)
				var m_neg := m_val < 0
				var m_str := str(abs(m_val))
				var out_m := ""
				var cnt := 0
				for i in range(m_str.length() - 1, -1, -1):
					if cnt > 0 and cnt % 3 == 0:
						out_m = "." + out_m
					out_m = m_str[i] + out_m
					cnt += 1
				dinero_txt = ("-$ " if m_neg else "$ ") + out_m
		lbl_id_badge.text = "ID #%s" % id_mostrar
		lbl_estado.text = nombre_sync.to_upper()
		stat_valores[1].text = nivel_txt
		stat_valores[2].text = dinero_txt

	_refrescar_datos_perfil.call()

	# Si perfil_cargado llega tarde tras el timeout, refrescar la tarjeta en vivo
	if sb_sync and sb_sync.has_signal("perfil_cargado"):
		var _cb_late := func(_p: Dictionary) -> void:
			_refrescar_datos_perfil.call()
		sb_sync.perfil_cargado.connect(_cb_late)
		overlay.tree_exiting.connect(func():
			if is_instance_valid(sb_sync) and sb_sync.perfil_cargado.is_connected(_cb_late):
				sb_sync.perfil_cargado.disconnect(_cb_late)
		)

	# Transicion suave a estado VERIFICADO
	tw_pulse.kill()
	ring_outer.modulate.a = 1.0
	sb_outer.bg_color = Color(0.22, 0.84, 0.48, 0.16)
	sb_outer.shadow_color = Color(0.22, 0.84, 0.48, 0.30)
	sb_pdot.bg_color = Color(0.30, 0.94, 0.54, 1.0)
	sb_prov.bg_color = Color(0.10, 0.28, 0.17, 0.48)
	sb_fill.bg_color = Color(0.30, 0.94, 0.54, 1.0)

	_avatar_listo[0] = true
	if avatar_rect.texture == null:
		lbl_icon.visible = false
		check_ico.visible = true
	else:
		lbl_icon.visible = false
		check_ico.visible = false
		avatar_rect.visible = true
		avatar_rect.modulate.a = 0.0
		create_tween().tween_property(avatar_rect, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC)
		verified_dot.visible = true
		verified_dot.pivot_offset = verified_dot.size * 0.5
		verified_dot.scale = Vector2(0.4, 0.4)
		create_tween().tween_property(verified_dot, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var sfx_path := "res://recursos/efectos/checkpoint.mp3"
	if ResourceLoader.exists(sfx_path):
		var sfx := AudioStreamPlayer.new()
		sfx.stream = load(sfx_path)
		sfx.volume_db = -4.0
		add_child(sfx)
		sfx.finished.connect(sfx.queue_free)
		sfx.play()

	ring_wrap.pivot_offset = ring_wrap.size * 0.5
	ring_wrap.scale = Vector2(0.88, 0.88)
	create_tween().tween_property(ring_wrap, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	lbl_prov.text = "CONEXION %s ACTIVA" % prov_txt
	lbl_prov.add_theme_color_override("font_color", Color(0.42, 0.96, 0.64, 1.0))
	badge_id.visible = true

	lbl_kicker.text = "BIENVENIDO DE VUELTA"
	lbl_kicker.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.92))
	lbl_estado.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0, 1.0))
	lbl_telemetria.text = "CUENTA VERIFICADA  ·  LISTO PARA TRABAJAR"
	lbl_telemetria.add_theme_color_override("font_color", Color(0.38, 0.92, 0.58, 0.96))

	stat_valores[0].text = prov_txt
	stat_valores[2].add_theme_color_override("font_color", Color(0.96, 0.80, 0.42, 1.0))

	# Ocultar barra suavemente y revelar resumen + botones
	barra.visible = false
	stats_row.visible = true
	hbox_btns.visible = true
	var tw_rev := create_tween().set_parallel(true)
	tw_rev.tween_property(stats_row, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC)
	tw_rev.tween_property(hbox_btns, "modulate:a", 1.0, 0.32).set_delay(0.06).set_trans(Tween.TRANS_CUBIC)

	btn_continuar.pressed.connect(func():
		btn_continuar.disabled = true
		_entrar_al_juego(_nombre_actual[0])
	)
	btn_cambiar.pressed.connect(func():
		var sb := get_node_or_null("/root/SupabaseManager")
		if sb and sb.has_method("cerrar_sesion"):
			sb.cerrar_sesion()
		overlay.queue_free()
		if panel_login:
			panel_login.visible = true
	)

func _on_supabase_auth_error(mensaje: String) -> void:
	_clear_auth_timeout()
	_show_loading(false)
	_mostrar_error(label_error_login, mensaje)

func _on_supabase_sesion_refrescada(exito: bool) -> void:
	if not exito:
		_clear_auth_timeout()
		_show_loading(false)

func _on_cancelar_oauth_pressed() -> void:
	_clear_auth_timeout()
	_show_loading(false)
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("cancelar_oauth_pendiente"):
		sb.cancelar_oauth_pendiente()

func _on_google_pressed() -> void:
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("iniciar_sesion_oauth"):
		_show_loading(true, "Abriendo Google en el navegador...")
		_start_auth_timeout("inicio de sesión con Google", 180.0)
		sb.iniciar_sesion_oauth("google")
		return
	if not _ensure_backend_available("login con Google"): return
	
	_show_loading(true, "Conectando con Google...")
	_start_auth_timeout("inicio de sesión con Google")
	var backend = _get_firebase_backend()
	print("[LoginScreen] _on_google_pressed - backend:", backend, "autoload Firebase:", get_node_or_null("/root/Firebase") != null)
	if not backend:
		_show_loading(false)
		_clear_auth_timeout()
		_mostrar_error(label_error_login, "Firebase no está disponible.")
		return
	# Preferimos el autoload `Firebase` (módulo `auth`)
	if backend and "auth" in backend:
		var fb = backend
		if fb.auth and fb.auth.has_method("sign_in_with_google"):
			print("[LoginScreen] forcing sign_out and brief wait to show picker")
			# Intentamos cerrar sesión en Firebase Y en Google Play Services si el plugin lo soporta
			if fb.auth.has_method("sign_out"):
				fb.auth.sign_out()
			
			# Si el backend base tiene un método específico para revocar o limpiar Google
			if backend.has_method("googleSignOut"):
				backend.googleSignOut()
			elif backend.has_method("signOutFromGoogle"):
				backend.signOutFromGoogle()
				
			await get_tree().create_timer(0.6).timeout # Aumentamos espera para asegurar proceso
			print("[LoginScreen] calling fb.auth.sign_in_with_google()")
			fb.auth.sign_in_with_google()
		else:
			_show_loading(false)
			_clear_auth_timeout()
			_mostrar_error(label_error_login, "El autoload 'Firebase' no expone 'sign_in_with_google'.")
		return
	# Fallback al plugin nativo (camelCase)
	# Intentar usar el wrapper Auth.gd aunque no exista el autoload
	if backend:
		var auth_wrapper = preload("res://addons/GodotFirebaseAndroid/modules/Auth.gd").new()
		auth_wrapper._plugin_singleton = backend

		# Fallback al plugin nativo (camelCase)
		if backend.has_method("signOut"):
			print("[LoginScreen] calling backend.signOut() and brief wait to show picker")
			backend.signOut()
		elif backend.has_method("sign_out"):
			print("[LoginScreen] calling backend.sign_out() and brief wait to show picker")
			backend.sign_out()
		
		# Intento de forzar salida de Google específicamente
		if backend.has_method("googleSignOut"):
			backend.googleSignOut()
		
		await get_tree().create_timer(0.6).timeout

		if auth_wrapper.has_method("sign_in_with_google"):
			print("[LoginScreen] calling auth_wrapper.sign_in_with_google()")
			auth_wrapper.sign_in_with_google()
			return
		
		if backend.has_method("signInWithGoogle"):
			print("[LoginScreen] calling backend.signInWithGoogle()")
			backend.signInWithGoogle()
			return
		if backend.has_method("sign_in_with_google"):
			print("[LoginScreen] calling backend.sign_in_with_google()")
			backend.sign_in_with_google()
			return
		# Ningún método conocido: listar métodos expuestos para depuración
		var method_names: Array = []
		var mlist = backend.get_method_list()
		for m in mlist:
			if typeof(m) == TYPE_DICTIONARY and m.has("name"):
				method_names.append(m["name"])
			else:
				method_names.append(str(m))
		print("[LoginScreen] Backend methods:", method_names)
		_show_loading(false)
		_clear_auth_timeout()
		_mostrar_error(label_error_login, "Métodos expuestos: " + str(method_names))
		return
	else:
		_show_loading(false)
		_clear_auth_timeout()
		_mostrar_error(label_error_login, "El plugin no contiene el método 'signInWithGoogle'.")

func _on_ingresar_pressed() -> void:
	# Aquí puedes implementar el inicio clásico de sesión por Email/Password si lo requieres
	var email = input_email_login.text.strip_edges()
	var password = input_pass_login.text.strip_edges()
	
	if email.is_empty() or password.is_empty():
		_mostrar_error(label_error_login, "Por favor rellena todos los campos.")
		return
		
	if not _ensure_backend_available("login por Email"): return
	
	_show_loading(true, "Iniciando sesión...")
	_start_auth_timeout("login por Email")
	var backend = _get_firebase_backend()
	if backend and "auth" in backend:
		var fb = backend
		if fb.auth and fb.auth.has_method("sign_in_with_email_password"):
			fb.auth.sign_in_with_email_password(email, password)
		elif fb.auth and fb.auth.has_method("sign_in"):
			fb.auth.sign_in(email, password)
		else:
			_show_loading(false)
			_clear_auth_timeout()
			_mostrar_error(label_error_login, "El autoload 'Firebase' no soporta login por Email.")
	else:
		if backend.has_method("signInWithEmailPassword"):
			backend.signInWithEmailPassword(email, password)
		elif backend.has_method("sign_in_with_email_password"):
			backend.sign_in_with_email_password(email, password)
		else:
			_show_loading(false)
			_clear_auth_timeout()
			_mostrar_error(label_error_login, "El plugin nativo no soporta login por Email.")

func _on_registrar_pressed() -> void:
	if panel_login:
		panel_login.visible = false
	if panel_registro:
		panel_registro.visible = true

func _on_test_guardar_pressed() -> void:
	if not _ensure_backend_available("test de guardado"): return
	_show_firestore_feedback = true

	_show_loading(true, "Verificando sesión en Firestore...")
	var backend = _get_firebase_backend()
	var fb = null
	var datos: Node = get_node_or_null("/root/DatosUsuario")
	var uid: String = ""

	# Verificación de inicio de sesión nativo (soportar autoload `Firebase` o plugin nativo)
	var logged_in = false
	if backend and "auth" in backend:
		fb = backend
		if fb.auth and fb.auth.has_method("is_signed_in"):
			logged_in = fb.auth.is_signed_in()
	elif backend and backend.has_method("isSignedIn"):
		logged_in = backend.isSignedIn()
	elif backend and backend.has_method("is_signed_in"):
		logged_in = backend.is_signed_in()

	if not logged_in:
		# Si no está logueado, forzamos inicio anónimo temporal para el test
		if backend and "auth" in backend:
			if fb and fb.auth and fb.auth.has_method("sign_in_anonymously"):
				_start_auth_timeout("autenticación anónima")
				_update_loading_text("Creando sesión anónima de prueba...")
				fb.auth.sign_in_anonymously()
				return
		else:
			if backend.has_method("signInAnonymously"):
				_start_auth_timeout("autenticación anónima")
				_update_loading_text("Creando sesión anónima de prueba...")
				backend.signInAnonymously()
				return
			elif backend.has_method("sign_in_anonymously"):
				_start_auth_timeout("autenticación anónima")
				_update_loading_text("Creando sesión anónima de prueba...")
				backend.sign_in_anonymously()
				return
		
		_show_loading(false)
		_mostrar_error(label_error_login, "No hay sesión activa y no se soporta login anónimo.")
		return

	# Si ya está logueado, extraemos su UID nativo
	if backend and "auth" in backend:
		if fb and fb.auth and fb.auth.has_method("get_current_user_data"):
			var current_user = fb.auth.get_current_user_data()
			var normalized: Dictionary = _normalize_auth_user(current_user)
			uid = normalized.uid
	elif backend and backend.has_method("getCurrentUser"):
		var current_user = backend.getCurrentUser()
		var normalized: Dictionary = _normalize_auth_user(current_user)
		uid = normalized.uid
	elif backend and backend.has_method("get_current_user_data"):
		var current_user = backend.get_current_user_data()
		var normalized: Dictionary = _normalize_auth_user(current_user)
		uid = normalized.uid
	elif datos and str(datos.firebase_uid).strip_edges() != "":
		uid = str(datos.firebase_uid)

	if uid.is_empty():
		_show_loading(false)
		_mostrar_error(label_error_login, "Imposible recuperar un ID de usuario válido.")
		return

	_do_test_guardar(uid)

func _on_invitado_pressed() -> void:
	# Acceso local como invitado: crear perfil local y entrar al juego
	_show_loading(true, "Entrando como invitado...")
	var datos: Node = get_node_or_null("/root/DatosUsuario")
	var guest_name: String = "Invitado"
	if datos:
		if datos.has_method("generar_nombre_aleatorio"):
			guest_name = datos.generar_nombre_aleatorio()
		else:
			guest_name = "Invitado%d" % randi()
		# Forzar sesión local: sin firebase_uid (offline)
		datos.firebase_uid = ""
		if datos.has_method("set_nombre_usuario"):
			datos.set_nombre_usuario(guest_name, true)
		elif datos.has_method("_crear_nuevo_perfil"):
			datos._crear_nuevo_perfil(guest_name)
		else:
			datos.nombre_usuario = guest_name
			if datos.has_method("save_local"):
				datos.save_local()

	# Entrar al juego usando el flujo normal de LoginScreen
	_entrar_al_juego(guest_name)

func _do_test_guardar(uid: String) -> void:
	_update_loading_text("Subiendo datos de prueba a Firestore...")
	var backend = _get_firebase_backend()
	
	# Construimos el diccionario de datos clásico de logística
	var info_tabla: Dictionary = {
		"test_write": true,
		"timestamp": Time.get_ticks_msec(),
		"motor_status": "ok"
	}
	
	# El nuevo plugin soporta subida directa de colecciones y documentos usando diccionarios estructurados
	# Autoload wrapper (Firestore)
	if backend and "firestore" in backend:
		var fb = backend
		if fb.firestore and fb.firestore.has_method("set_document"):
			fb.firestore.set_document("conductores", uid, info_tabla, true)
			return

	# Plugin nativo (camelCase)
	if backend and backend.has_method("firestoreSetDocument"):
		backend.firestoreSetDocument("conductores", uid, info_tabla, true)
		return
	# Compatibilidad: método snake_case directo
	if backend and backend.has_method("set_document"):
		backend.set_document("conductores", uid, info_tabla, true)
		return

	_show_loading(false)
	_mostrar_error(label_error_login, "El plugin no soporta el método directo 'set_document'.")

func _request_firestore_profile(uid: String) -> bool:
	var backend = _get_firebase_backend()
	if not backend:
		return false
	_pending_firestore_get_kind = "profile"

	if backend and "firestore" in backend:
		var fb = backend
		if fb.firestore and fb.firestore.has_method("get_document"):
			fb.firestore.get_document("conductores", uid)
			return true

	if backend.has_method("firestoreGetDocument"):
		backend.firestoreGetDocument("conductores", uid)
		return true

	if backend.has_method("get_document"):
		backend.get_document("conductores", uid)
		return true

	return false


func _request_public_id_counter() -> bool:
	var backend = _get_firebase_backend()
	if not backend:
		return false
	_pending_firestore_get_kind = "public_id_scan"
	var accounts_collection: String = "conductores"
	if backend and "firestore" in backend:
		var fb = backend
		if fb.firestore and fb.firestore.has_method("get_documents_in_collection"):
			fb.firestore.get_documents_in_collection(accounts_collection)
			return true
	if backend.has_method("firestoreGetDocumentsInCollection"):
		backend.firestoreGetDocumentsInCollection(accounts_collection)
		return true
	if backend.has_method("get_documents_in_collection"):
		backend.get_documents_in_collection(accounts_collection)
		return true
	return false


func _extract_firestore_document_data(result_data) -> Dictionary:
	if typeof(result_data) != TYPE_DICTIONARY:
		return {}
	if result_data.has("data") and typeof(result_data.get("data")) == TYPE_DICTIONARY:
		var data_result: Dictionary = result_data.get("data")
		if data_result.has("fields") and typeof(data_result.get("fields")) == TYPE_DICTIONARY:
			return _decode_firestore_fields(data_result.get("fields"))
		return data_result
	if result_data.has("document") and typeof(result_data.get("document")) == TYPE_DICTIONARY:
		var document_data: Dictionary = result_data.get("document")
		if document_data.has("data") and typeof(document_data.get("data")) == TYPE_DICTIONARY:
			var nested_data: Dictionary = document_data.get("data")
			if nested_data.has("fields") and typeof(nested_data.get("fields")) == TYPE_DICTIONARY:
				return _decode_firestore_fields(nested_data.get("fields"))
			return nested_data
		if document_data.has("fields") and typeof(document_data.get("fields")) == TYPE_DICTIONARY:
			return _decode_firestore_fields(document_data.get("fields"))
		return document_data
	return result_data


func _decode_firestore_fields(fields: Dictionary) -> Dictionary:
	var decoded: Dictionary = {}
	for key in fields.keys():
		decoded[key] = _decode_firestore_value(fields.get(key))
	return decoded


func _decode_firestore_value(raw_value):
	if typeof(raw_value) != TYPE_DICTIONARY:
		return raw_value
	if raw_value.has("integerValue"):
		return int(raw_value.get("integerValue", 0))
	if raw_value.has("doubleValue"):
		return float(raw_value.get("doubleValue", 0.0))
	if raw_value.has("stringValue"):
		return str(raw_value.get("stringValue", ""))
	if raw_value.has("booleanValue"):
		return bool(raw_value.get("booleanValue", false))
	return raw_value


func _extract_firestore_documents(result_data) -> Array:
	var raw_documents: Array = []
	if typeof(result_data) == TYPE_ARRAY:
		raw_documents = result_data
	elif typeof(result_data) == TYPE_DICTIONARY:
		if result_data.has("documents") and typeof(result_data.get("documents")) == TYPE_ARRAY:
			raw_documents = result_data.get("documents")
		elif result_data.has("data"):
			var data_block = result_data.get("data")
			if typeof(data_block) == TYPE_ARRAY:
				raw_documents = data_block
			elif typeof(data_block) == TYPE_DICTIONARY:
				if data_block.has("documents") and typeof(data_block.get("documents")) == TYPE_ARRAY:
					raw_documents = data_block.get("documents")
				elif data_block.has("values") and typeof(data_block.get("values")) == TYPE_ARRAY:
					raw_documents = data_block.get("values")
		elif result_data.has("result") and typeof(result_data.get("result")) == TYPE_ARRAY:
			raw_documents = result_data.get("result")
		elif result_data.has("items") and typeof(result_data.get("items")) == TYPE_ARRAY:
			raw_documents = result_data.get("items")

	var decoded_documents: Array = []
	for raw_document in raw_documents:
		if typeof(raw_document) == TYPE_DICTIONARY:
			var document_data: Dictionary = _extract_firestore_document_data(raw_document)
			if not document_data.is_empty():
				decoded_documents.append(document_data)
	return decoded_documents


func _extract_public_id_number(candidate_value) -> int:
	var candidate: String = str(candidate_value).strip_edges()
	if not candidate.begins_with("NT"):
		return 0
	var suffix: String = candidate.substr(2)
	if suffix == "":
		return 0
	for character in suffix:
		if character < "0" or character > "9":
			return 0
	return int(suffix)


func _resolve_next_public_id_number(result_data) -> int:
	var documents: Array = _extract_firestore_documents(result_data)
	var max_number: int = 0
	for document in documents:
		if typeof(document) != TYPE_DICTIONARY:
			continue
		var document_data: Dictionary = document
		var public_id_number: int = int(document_data.get("public_id_number", 0))
		if public_id_number <= 0:
			public_id_number = _extract_public_id_number(document_data.get("public_id", document_data.get("id_usuario", "")))
		if public_id_number > max_number:
			max_number = public_id_number
	return max_number + 1

# --- CALLBACKS DEL PLUGIN NATIVO (RESPUESTAS) ---

func _on_auth_success(user_data) -> void:
	_clear_auth_timeout()
	_show_loading(false)
	print("[LoginScreen] _on_auth_success raw:", user_data)
	var normalized_user: Dictionary = _normalize_auth_user(user_data)
	print("[LoginScreen] _on_auth_success normalized:", normalized_user)
	if str(normalized_user.get("uid", "")).strip_edges() == "":
		# No se obtuvo UID válido: evitar entrar automáticamente
		_mostrar_error(label_error_login, "No se seleccionó una cuenta válida. Intenta de nuevo.")
		return

	id_temp = str(normalized_user.get("uid", ""))
	
	# Usar el nombre de Google si está disponible, de lo contrario el nickname del correo.
	var final_name: String = str(normalized_user.get("name", "Conductor"))
	# Si el nombre detectado es genérico o sigue siendo "Conductor", intentamos forzar la obtención desde user_data
	if final_name == "" or final_name == "Conductor":
		if typeof(user_data) == TYPE_DICTIONARY:
			# Intentar llaves alternativas de Google Play Services
			final_name = str(user_data.get("displayName", user_data.get("name", "")))
		
		# Si después de intentar extraerlo sigue vacío, usamos el email
		if final_name == "" or final_name == "Conductor":
			var normalized_email: String = str(normalized_user.get("email", ""))
			if normalized_email != "":
				var email_parts: Array = normalized_email.split("@")
				if email_parts.size() > 0:
					final_name = email_parts[0]
	
	print("[LoginScreen] Nombre final asignado (identidad Google):", final_name)

	var datos: Node = get_node_or_null("/root/DatosUsuario")
	if datos and datos.has_method("apply_authenticated_profile"):
		var applied_profile: Dictionary = datos.apply_authenticated_profile(user_data, final_name, false)
		id_temp = str(applied_profile.get("uid", id_temp))
		final_name = str(applied_profile.get("name", final_name))
		print("[LoginScreen] Perfil sincronizado en DatosUsuario:", applied_profile)
	elif datos:
		datos.firebase_uid = id_temp
		datos.nombre_usuario = final_name
		if datos.has_method("save_local"): 
			datos.save_local()
			print("[LoginScreen] Datos guardados localmente para:", final_name)

	_pending_profile_fetch_uid = id_temp
	_pending_profile_name = final_name
	if _request_firestore_profile(id_temp):
		_show_loading(true, "Cargando progreso de tu cuenta...")
		return

	print("[LoginScreen] Firestore get_document no disponible; entrando con perfil base autenticado.")
	_pending_profile_fetch_uid = ""
	_pending_profile_name = ""
	_entrar_al_juego(final_name)

func _on_auth_failed(error_msg: String) -> void:
	_clear_auth_timeout()
	_show_loading(false)
	_mostrar_error(label_error_login, "Error de Firebase: " + error_msg)

func _on_test_document_written(_result_data) -> void:
	if _show_firestore_feedback:
		_show_firestore_feedback = false
		_show_loading(false)
		_mostrar_error(label_error_login, "¡ÉXITO! Datos sincronizados en la nube.")
	else:
		print("[LoginScreen] Firestore write_task_completed")

func _on_test_document_failed(error_msg) -> void:
	_show_firestore_feedback = false
	_show_loading(false)
	_mostrar_error(label_error_login, "Fallo al escribir en Firestore: " + str(error_msg))

func _on_firestore_document_loaded(result_data) -> void:
	if _pending_profile_fetch_uid == "":
		return

	print("[LoginScreen] Firestore get_task_completed:", result_data)
	var final_name: String = _pending_profile_name
	var datos: Node = get_node_or_null("/root/DatosUsuario")
	if _pending_firestore_get_kind == "public_id_scan":
		if datos and datos.has_method("set_public_id_number"):
			var next_number: int = _resolve_next_public_id_number(result_data)
			var assigned_id: String = str(datos.set_public_id_number(next_number, true, true))
			print("[LoginScreen] ID publico asignado:", assigned_id)
			final_name = datos.nombre_usuario
	else:
		if datos and datos.has_method("apply_firestore_profile"):
			var profile_result: Dictionary = datos.apply_firestore_profile(result_data, final_name)
			final_name = str(profile_result.get("name", final_name))
			print("[LoginScreen] Perfil remoto aplicado:", profile_result)
			if bool(profile_result.get("needs_public_id_assignment", false)):
				if _request_public_id_counter():
					_show_loading(true, "Asignando ID publico...")
					return

	_pending_profile_fetch_uid = ""
	_pending_profile_name = ""
	_pending_firestore_get_kind = ""
	_entrar_al_juego(final_name)

# --- FLUJO FINAL DEL JUEGO ---

func _on_confirmar_nombre_pressed() -> void:
	var nombre_elegido = input_nombre_final.text.strip_edges()
	if nombre_elegido.length() < 3:
		_mostrar_error(label_error_nombre, "Nombre demasiado corto (mínimo 3).")
		return
		
	_show_loading(true, "Sincronizando perfil...")
	var datos: Node = get_node_or_null("/root/DatosUsuario")
	if datos:
		if datos.has_method("set_nombre_usuario"):
			datos.set_nombre_usuario(nombre_elegido, true)
		else:
			datos.firebase_uid = id_temp
			datos.nombre_usuario = nombre_elegido
			if datos.has_method("save_local"): datos.save_local()

	_entrar_al_juego(nombre_elegido)

func _entrar_al_juego(nombre_pj: String) -> void:
	# Detener la música de login antes de cambiar de escena
	_stop_login_music()
	_show_loading(true, "Bienvenido, " + nombre_pj + "! Entrando a Nuestra Tierra...")
	print("[LoginScreen] _entrar_al_juego called with:", nombre_pj, " id_temp:", id_temp)
	var discord = get_node_or_null("/root/DiscordBot")
	if discord: discord.enviar_anuncio_pro(nombre_pj)

	var world_path = "res://interfaz/sistema/escena_carga.tscn"
	var datos: Node = get_node_or_null("/root/DatosUsuario")
	if datos:
		# Forzamos que la siguiente escena sea Main-Menu.tscn
		datos.next_scene = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
		print("[LoginScreen] DatosUsuario.next_scene (destinatario final) set to:", datos.next_scene)

	print("[LoginScreen] world_path:", world_path, " exists:", ResourceLoader.exists(world_path))
	if ResourceLoader.exists(world_path):
		# Si ya se precargó en segundo plano durante el análisis de cuenta, cambiar al instante sin congelamiento
		var st_carga := ResourceLoader.load_threaded_get_status(world_path)
		if st_carga == ResourceLoader.THREAD_LOAD_LOADED:
			var escena_precargada := ResourceLoader.load_threaded_get(world_path) as PackedScene
			if escena_precargada:
				var err_packed := get_tree().change_scene_to_packed(escena_precargada)
				print("[LoginScreen] change_scene_to_packed (precargada) returned:", err_packed)
				if err_packed == OK:
					return
		# Intentamos cambiar de escena inmediatamente y registramos el código de error
		var err = get_tree().change_scene_to_file(world_path)
		print("[LoginScreen] change_scene_to_file returned:", err)
		if err != OK:
			# Fallback: intentar con call_deferred
			get_tree().call_deferred("change_scene_to_file", world_path)
			# Si aun así falla, intentar ir directo al Perfil_Menu como último recurso
			var menu_path = "res://interfaz/pantallas/perfil/Perfil_Menu.tscn"
			print("[LoginScreen] intentando fallback a Main-Menu:", menu_path, "exists:", ResourceLoader.exists(menu_path))
			if ResourceLoader.exists(menu_path):
				var err2 = get_tree().change_scene_to_file(menu_path)
				print("[LoginScreen] fallback change_scene_to_file returned:", err2)
				if err2 != OK:
					get_tree().call_deferred("change_scene_to_file", menu_path)
		return
	else:
		_show_loading(false)
		_mostrar_error(label_error_nombre, "Error: Escena de carga inaccesible.")

# --- UTILIDADES DE INTERFAZ Y DISEÑO ---

func _reset_ui() -> void:
	_clear_auth_timeout()
	if panel_login:
		panel_login.visible = true
	if panel_registro:
		panel_registro.visible = false
	if panel_nombre_usuario:
		panel_nombre_usuario.visible = false
	if loading_overlay:
		loading_overlay.visible = false

func _conectar_red_social(node_path: String, url: String) -> void:
	var node = get_node_or_null(node_path)
	if node:
		if not node.pressed.is_connected(OS.shell_open):
			node.pressed.connect(OS.shell_open.bind(url))
	elif DEBUG:
		print("LoginScreen: Nodo de red social no encontrado: ", node_path)

func _crear_barra_legal_login() -> void:
	if get_node_or_null("BarraLegalLogin"):
		return
	var hbox := HBoxContainer.new()
	hbox.name = "BarraLegalLogin"
	hbox.anchor_left = 0.0
	hbox.anchor_right = 0.0
	hbox.anchor_top = 1.0
	hbox.anchor_bottom = 1.0
	hbox.offset_left = 56.0
	hbox.offset_right = 1040.0
	hbox.offset_top = -56.0
	hbox.offset_bottom = -18.0
	hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	hbox.add_theme_constant_override("separation", 18)

	var items := [
		["PRIVACIDAD", "privacidad", "Nuestra Tierra recopila unicamente los datos necesarios para tu cuenta (correo, nombre de usuario y progreso de juego en Supabase) y anuncios gestionados por Google AdMob. Nunca vendemos tu informacion personal."],
		["TERMINOS", "terminos", "Al iniciar sesion en Nuestra Tierra aceptas respetar las normas de convivencia en Convoy Online y no utilizar trampas, mods ni modificaciones no autorizadas."],
		["ELIMINAR DATOS", "eliminacion", "Puedes solicitar la eliminacion total de tu cuenta y datos asociados desde nuestros canales oficiales de soporte o la configuracion web."],
		["SOPORTE", "soporte", "Contacta al equipo de Panter Studio desde nuestro servidor oficial de Discord o redes sociales."],
	]
	for i in items.size():
		var item: Array = items[i]
		var b := Button.new()
		b.text = item[0]
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if FONT: b.add_theme_font_override("font", FONT)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92, 0.78))
		b.add_theme_color_override("font_hover_color", Color(0.95, 0.76, 0.36, 1.0))
		b.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		b.add_theme_constant_override("shadow_offset_x", 0)
		b.add_theme_constant_override("shadow_offset_y", 2)
		var clave: String = item[1]
		var titulo_m: String = item[0]
		var cuerpo_m: String = item[2]
		b.pressed.connect(func():
			var sm := get_node_or_null("/root/SettingsManager")
			if sm and sm.has_method("abrir_url_legal"):
				sm.call("abrir_url_legal", clave)
			else:
				_mostrar_modal_legal(titulo_m, cuerpo_m)
		)
		hbox.add_child(b)
		if i < items.size() - 1:
			var dot := Label.new()
			dot.text = "·"
			dot.add_theme_font_size_override("font_size", 18)
			dot.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.65))
			hbox.add_child(dot)

	add_child(hbox)

func _show_loading(should_show: bool, text: String = "Cargando...") -> void:
	if loading_overlay:
		loading_overlay.visible = should_show
	_update_loading_text(text)

func _update_loading_text(text: String) -> void:
	if not loading_overlay:
		return
	var label = loading_overlay.find_child("Label", true, false)
	if label:
		if FONT:
			label.add_theme_font_override("font", FONT)
			label.add_theme_font_size_override("font_size", 30)
		label.text = text

func _mostrar_error(label: Label, msg: String) -> void:
	if label:
		label.text = msg
		label.modulate = Color.RED
		await get_tree().create_timer(4.0).timeout
		if label.text == msg: label.text = ""

func _aplicar_diseno_visual() -> void:
	# Entrada suave del panel lateral derecho (sin pisar el diseno de Login.tscn)
	if panel_login:
		panel_login.modulate.a = 0.0
		var target_left := panel_login.offset_left
		panel_login.offset_left = target_left + 70.0
		panel_login.offset_right = 70.0
		var tw := create_tween()
		tw.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel_login, "modulate:a", 1.0, 0.36)
		tw.tween_property(panel_login, "offset_left", target_left, 0.42)
		tw.tween_property(panel_login, "offset_right", 0.0, 0.42)

	# Carrusel con transicion de fundido suave entre los fondos de login
	_iniciar_carrusel_fondos()

	# Marca hero + estado + pilares del juego en el espacio izquierdo (sin tapar el camion)
	_construir_hero_izquierdo()

	# Botones de redes sociales mas grandes con iconos SVG vectoriales y acento de marca al hover
	_estilizar_botones_redes()

	# Hover scale en BtnGoogle (manteniendo el estilo blanco limpio de Login.tscn)
	var btn_g := get_node_or_null("%BtnGoogle") as Button
	if btn_g and not btn_g.mouse_entered.is_connected(_on_btn_login_hover_enter.bind(btn_g)):
		btn_g.mouse_entered.connect(_on_btn_login_hover_enter.bind(btn_g))
		btn_g.mouse_exited.connect(_on_btn_login_hover_exit.bind(btn_g))

	# Aplicar fuente consistente (sin inflar BtnGoogle a 36px)
	for input in [input_email_login, input_pass_login, input_nombre_final]:
		if input:
			input.add_theme_font_override("font", FONT)
			input.add_theme_font_size_override("font_size", 28)

	for lbl in [label_error_login, label_error_reg, label_error_nombre]:
		if lbl:
			lbl.add_theme_font_override("font", FONT)
			lbl.add_theme_font_size_override("font_size", 18)


var _fondos_login: Array[Texture2D] = []
var _fondo_idx: int = 0
var _fondo_activo: bool = false

func _cargar_textura_fondo(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		var res := load(ruta) as Texture2D
		if res:
			return res
	var abs_path := ProjectSettings.globalize_path(ruta)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _iniciar_carrusel_fondos() -> void:
	var fondo := get_node_or_null("Fondo") as TextureRect
	if not fondo:
		return

	_fondos_login.clear()
	for ruta in [
		"res://recursos/ui/fondo_login.png",
		"res://recursos/ui/fondo_login_2.png",
		"res://recursos/ui/fondo_login_3.png",
	]:
		var tex := _cargar_textura_fondo(ruta)
		if tex:
			_fondos_login.append(tex)

	# Ken Burns muy sutil en el fondo panoramico
	var piv := fondo.size * 0.5 if fondo.size.x > 10.0 else Vector2(1196.0, 540.0)
	fondo.pivot_offset = piv
	var tw_bg := create_tween().set_loops()
	tw_bg.tween_property(fondo, "scale", Vector2(1.05, 1.05), 18.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_bg.tween_property(fondo, "scale", Vector2.ONE, 18.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if _fondos_login.size() < 2 or _fondo_activo:
		return

	var overlay := get_node_or_null("FondoCrossfade") as TextureRect
	if not overlay:
		overlay = TextureRect.new()
		overlay.name = "FondoCrossfade"
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		overlay.modulate.a = 0.0
		overlay.pivot_offset = piv
		add_child(overlay)
		move_child(overlay, fondo.get_index() + 1)

	var tw_ov := create_tween().set_loops()
	tw_ov.tween_property(overlay, "scale", Vector2(1.05, 1.05), 18.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_ov.tween_property(overlay, "scale", Vector2.ONE, 18.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_fondo_activo = true
	_fondo_idx = 0
	_ciclar_fondo_login(fondo, overlay)

func _exit_tree() -> void:
	_fondo_activo = false

func _ciclar_fondo_login(base: TextureRect, overlay: TextureRect) -> void:
	while _fondo_activo and is_instance_valid(base) and is_instance_valid(overlay):
		await get_tree().create_timer(7.5).timeout
		if not is_instance_valid(base) or not is_instance_valid(overlay):
			return
		var next_idx := (_fondo_idx + 1) % _fondos_login.size()
		overlay.texture = _fondos_login[next_idx]
		overlay.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(overlay, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
		if not is_instance_valid(base) or not is_instance_valid(overlay):
			return
		base.texture = _fondos_login[next_idx]
		overlay.modulate.a = 0.0
		_fondo_idx = next_idx

func _construir_hero_izquierdo() -> void:
	if get_node_or_null("HeroIzquierdo"):
		return

	# Degradado sutil en el borde izquierdo para legibilidad sin oscurecer el camion
	var shade := TextureRect.new()
	shade.name = "HeroLeftShade"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_left = 0.0
	shade.anchor_right = 0.0
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.offset_right = 680.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.02, 0.03, 0.04, 0.68),
		Color(0.02, 0.03, 0.04, 0.24),
		Color(0.02, 0.03, 0.04, 0.0),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 256
	gtex.height = 8
	shade.texture = gtex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	# Colocar detras del PanelLogin y botones
	var idx_bg := 2
	if get_node_or_null("FondoBottomShade"):
		idx_bg = get_node("FondoBottomShade").get_index() + 1
	move_child(shade, idx_bg)

	var hero := Control.new()
	hero.name = "HeroIzquierdo"
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.anchor_left = 0.0
	hero.anchor_right = 0.0
	hero.anchor_top = 0.0
	hero.anchor_bottom = 1.0
	hero.offset_right = 1120.0
	add_child(hero)
	if panel_login:
		move_child(hero, panel_login.get_index())

	# --- Bloque superior izquierdo: Marca + Version + Estado en linea ---
	var top_col := VBoxContainer.new()
	top_col.name = "BrandTopCol"
	top_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_col.offset_left = 56.0
	top_col.offset_top = 48.0
	top_col.add_theme_constant_override("separation", 14)
	hero.add_child(top_col)

	var brand_row := HBoxContainer.new()
	brand_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_row.add_theme_constant_override("separation", 16)
	top_col.add_child(brand_row)

	var accent_bar := ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(6, 82)
	accent_bar.color = Color(0.88, 0.68, 0.28, 0.96)
	brand_row.add_child(accent_bar)

	var brand_txt := VBoxContainer.new()
	brand_txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_txt.add_theme_constant_override("separation", 6)
	brand_row.add_child(brand_txt)

	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 18)
	brand_txt.add_child(title_row)

	var lbl_name := Label.new()
	lbl_name.text = "NUESTRA TIERRA"
	if FONT: lbl_name.add_theme_font_override("font", FONT)
	lbl_name.add_theme_font_size_override("font_size", 46)
	lbl_name.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 0.98))
	lbl_name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.78))
	lbl_name.add_theme_constant_override("shadow_offset_y", 3)
	title_row.add_child(lbl_name)

	var ver := str(ProjectSettings.get_setting("application/config/version", "0.0.8"))
	var ver_pill := PanelContainer.new()
	ver_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_ver := StyleBoxFlat.new()
	sb_ver.bg_color = Color(0.88, 0.68, 0.28, 0.22)
	sb_ver.set_border_width_all(1)
	sb_ver.border_color = Color(0.88, 0.68, 0.28, 0.80)
	sb_ver.set_corner_radius_all(8)
	sb_ver.content_margin_left = 12
	sb_ver.content_margin_right = 12
	sb_ver.content_margin_top = 5
	sb_ver.content_margin_bottom = 5
	ver_pill.add_theme_stylebox_override("panel", sb_ver)
	var lbl_ver := Label.new()
	lbl_ver.text = "v%s" % ver
	if FONT: lbl_ver.add_theme_font_override("font", FONT)
	lbl_ver.add_theme_font_size_override("font_size", 17)
	lbl_ver.add_theme_color_override("font_color", Color(0.96, 0.80, 0.42, 1.0))
	ver_pill.add_child(lbl_ver)
	title_row.add_child(ver_pill)

	var lbl_sub := Label.new()
	lbl_sub.text = "SIMULADOR DE TRABAJOS  ·  COLOMBIA"
	if FONT: lbl_sub.add_theme_font_override("font", FONT)
	lbl_sub.add_theme_font_size_override("font_size", 21)
	lbl_sub.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94, 0.90))
	lbl_sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.78))
	lbl_sub.add_theme_constant_override("shadow_offset_y", 2)
	brand_txt.add_child(lbl_sub)

	# Capsula de estado en vivo con punto verde titilando
	var status_pill := PanelContainer.new()
	status_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sb_st := StyleBoxFlat.new()
	sb_st.bg_color = Color(0.04, 0.05, 0.07, 0.68)
	sb_st.set_border_width_all(1)
	sb_st.border_color = Color(1.0, 1.0, 1.0, 0.16)
	sb_st.set_corner_radius_all(20)
	sb_st.content_margin_left = 16
	sb_st.content_margin_right = 18
	sb_st.content_margin_top = 8
	sb_st.content_margin_bottom = 8
	status_pill.add_theme_stylebox_override("panel", sb_st)
	top_col.add_child(status_pill)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 10)
	status_pill.add_child(status_row)

	var dot_panel := Panel.new()
	dot_panel.custom_minimum_size = Vector2(12, 12)
	dot_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_dot := StyleBoxFlat.new()
	sb_dot.bg_color = Color(0.24, 0.90, 0.50, 1.0)
	sb_dot.set_corner_radius_all(6)
	dot_panel.add_theme_stylebox_override("panel", sb_dot)
	status_row.add_child(dot_panel)

	var lbl_st := Label.new()
	lbl_st.text = "CONVOY 24/7 EN LINEA"
	if FONT: lbl_st.add_theme_font_override("font", FONT)
	lbl_st.add_theme_font_size_override("font_size", 16)
	lbl_st.add_theme_color_override("font_color", Color(0.88, 0.96, 0.91, 0.95))
	status_row.add_child(lbl_st)

	var tw_dot := create_tween().set_loops()
	tw_dot.tween_property(dot_panel, "modulate:a", 0.30, 0.85).set_trans(Tween.TRANS_SINE)
	tw_dot.tween_property(dot_panel, "modulate:a", 1.0, 0.85).set_trans(Tween.TRANS_SINE)

	# --- Tira compacta inferior izquierda: 3 pilares del juego ---
	var cards_row := HBoxContainer.new()
	cards_row.name = "HeroFeaturesRow"
	cards_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards_row.anchor_left = 0.0
	cards_row.anchor_right = 0.0
	cards_row.anchor_top = 1.0
	cards_row.anchor_bottom = 1.0
	cards_row.offset_left = 56.0
	cards_row.offset_right = 1040.0
	cards_row.offset_top = -172.0
	cards_row.offset_bottom = -84.0
	cards_row.add_theme_constant_override("separation", 16)
	hero.add_child(cards_row)

	var features := [
		["CONVOY ONLINE", "SALAS 24/7 Y MAPAS EN LINEA"],
		["RUTAS Y CARGA", "ENTREGAS Y MISIONES DIARIAS"],
		["EDITOR CON IA", "CREA MAPAS EN SEGUNDOS"],
	]
	var card_nodes: Array[Control] = []
	for f in features:
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb_c := StyleBoxFlat.new()
		sb_c.bg_color = Color(0.04, 0.05, 0.07, 0.58)
		sb_c.set_border_width_all(1)
		sb_c.border_width_top = 2
		sb_c.border_color = Color(0.88, 0.68, 0.28, 0.48)
		sb_c.set_corner_radius_all(12)
		sb_c.content_margin_left = 18
		sb_c.content_margin_right = 18
		sb_c.content_margin_top = 14
		sb_c.content_margin_bottom = 14
		card.add_theme_stylebox_override("panel", sb_c)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 5)
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(cv)

		var lt := Label.new()
		lt.text = f[0]
		if FONT: lt.add_theme_font_override("font", FONT)
		lt.add_theme_font_size_override("font_size", 16)
		lt.add_theme_color_override("font_color", Color(0.95, 0.78, 0.38, 0.96))
		cv.add_child(lt)

		var ld := Label.new()
		ld.text = f[1]
		if FONT: ld.add_theme_font_override("font", FONT)
		ld.add_theme_font_size_override("font_size", 12)
		ld.add_theme_color_override("font_color", Color(0.84, 0.87, 0.92, 0.76))
		cv.add_child(ld)

		cards_row.add_child(card)
		card_nodes.append(card)

	# Entrada escalonada suave
	top_col.modulate.a = 0.0
	top_col.offset_left = 34.0
	var tw_top := create_tween()
	tw_top.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_top.tween_property(top_col, "modulate:a", 1.0, 0.42)
	tw_top.tween_property(top_col, "offset_left", 56.0, 0.45)

	for i in card_nodes.size():
		var cn := card_nodes[i]
		cn.modulate.a = 0.0
		var tw_c := create_tween()
		tw_c.tween_interval(0.14 + i * 0.08)
		tw_c.tween_property(cn, "modulate:a", 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_btn_login_hover_enter(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	create_tween().tween_property(ctrl, "scale", Vector2(1.02, 1.02), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _on_btn_login_hover_exit(ctrl: Control) -> void:
	ctrl.pivot_offset = ctrl.size * 0.5
	create_tween().tween_property(ctrl, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _mostrar_modal_legal(titulo: String, cuerpo: String) -> void:
	var prev := get_node_or_null("ModalLegalLogin")
	if prev:
		prev.queue_free()
	var bg := ColorRect.new()
	bg.name = "ModalLegalLogin"
	bg.color = Color(0.02, 0.03, 0.04, 0.82)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			bg.queue_free()
	)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 380)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.96)
	sb.set_border_width_all(1)
	sb.border_width_top = 3
	sb.border_color = Color(0.88, 0.68, 0.28, 0.88)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 38
	sb.content_margin_right = 38
	sb.content_margin_top = 32
	sb.content_margin_bottom = 32
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	card.add_child(vb)

	var lbl_t := Label.new()
	lbl_t.text = titulo
	lbl_t.add_theme_font_override("font", FONT)
	lbl_t.add_theme_font_size_override("font_size", 28)
	lbl_t.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 1.0))
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl_t)

	var lbl_c := Label.new()
	lbl_c.text = cuerpo
	lbl_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_c.add_theme_font_size_override("font_size", 22)
	lbl_c.add_theme_color_override("font_color", Color(0.88, 0.90, 0.93, 0.95))
	lbl_c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl_c)

	var btn_ok := Button.new()
	btn_ok.text = "ENTENDIDO"
	btn_ok.custom_minimum_size = Vector2(220, 58)
	btn_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_ok.add_theme_font_override("font", FONT)
	btn_ok.add_theme_font_size_override("font_size", 22)
	var sb_ok := StyleBoxFlat.new()
	sb_ok.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_ok.set_corner_radius_all(10)
	btn_ok.add_theme_stylebox_override("normal", sb_ok)
	btn_ok.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03))
	btn_ok.pressed.connect(func(): bg.queue_free())
	vb.add_child(btn_ok)

func _estilizar_botones_redes() -> void:
	var hbox := get_node_or_null("PanelLogin/VBoxContainer/HBoxContainer") as HBoxContainer
	if hbox:
		hbox.add_theme_constant_override("separation", 18)

	var config_redes := [
		["%Discord", "res://recursos/redes sociales/svg/discord.svg", Color(0.345, 0.396, 0.949, 0.95), "Discord"],
		["%Facebook", "res://recursos/redes sociales/svg/facebook.svg", Color(0.094, 0.467, 0.949, 0.95), "Facebook"],
		["%Instagram", "res://recursos/redes sociales/svg/instagram.svg", Color(0.882, 0.188, 0.424, 0.95), "Instagram"],
		["%Tiktok", "res://recursos/redes sociales/svg/tiktok.svg", Color(0.996, 0.173, 0.333, 0.95), "TikTok"],
		["%X", "res://recursos/redes sociales/svg/x.svg", Color(0.92, 0.94, 0.98, 0.95), "X"],
		["%Youtube", "res://recursos/redes sociales/svg/youtube.svg", Color(1.0, 0.0, 0.20, 0.95), "YouTube"],
		["%Whatsapp", "res://recursos/redes sociales/svg/whatsapp.svg", Color(0.145, 0.827, 0.400, 0.95), "WhatsApp"],
	]

	for entry in config_redes:
		var node_path: String = entry[0]
		var svg_path: String = entry[1]
		var brand_color: Color = entry[2]
		var nombre_red: String = entry[3]

		var btn := get_node_or_null(node_path) as TextureButton
		if not btn:
			continue
		if btn.get_node_or_null("BadgeBG"):
			continue

		btn.texture_normal = null
		btn.custom_minimum_size = Vector2(76, 76)
		btn.pivot_offset = Vector2(38, 38)
		btn.tooltip_text = nombre_red
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		# Fondo glass squircle
		var bg := Panel.new()
		bg.name = "BadgeBG"
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sb_norm := StyleBoxFlat.new()
		sb_norm.bg_color = Color(1.0, 1.0, 1.0, 0.06)
		sb_norm.set_border_width_all(1)
		sb_norm.border_color = Color(1.0, 1.0, 1.0, 0.14)
		sb_norm.set_corner_radius_all(18)
		bg.add_theme_stylebox_override("panel", sb_norm)
		btn.add_child(bg)

		# Estilo hover con color de marca y brillo suave
		var sb_hov := StyleBoxFlat.new()
		var es_claro := nombre_red == "X"
		sb_hov.bg_color = Color(0.16, 0.18, 0.22, 0.96) if es_claro else brand_color
		sb_hov.set_border_width_all(1)
		sb_hov.border_color = Color(1.0, 1.0, 1.0, 0.85) if es_claro else brand_color.lightened(0.28)
		sb_hov.set_corner_radius_all(18)
		sb_hov.shadow_size = 12
		sb_hov.shadow_color = Color(brand_color.r, brand_color.g, brand_color.b, 0.42)

		# Icono SVG vectorial nitido centrado
		var ico := TextureRect.new()
		ico.name = "BadgeIcon"
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.anchor_left = 0.5
		ico.anchor_top = 0.5
		ico.anchor_right = 0.5
		ico.anchor_bottom = 0.5
		ico.offset_left = -18.0
		ico.offset_top = -18.0
		ico.offset_right = 18.0
		ico.offset_bottom = 18.0
		ico.modulate = Color(0.92, 0.94, 0.98, 0.92)
		var tex: Texture2D = null
		if FileAccess.file_exists(svg_path):
			var svg_txt := FileAccess.get_file_as_string(svg_path)
			var img := Image.new()
			if img.load_svg_from_string(svg_txt, 4.0) == OK:
				tex = ImageTexture.create_from_image(img)
		if tex == null and ResourceLoader.exists(svg_path):
			tex = load(svg_path) as Texture2D
		ico.texture = tex
		btn.add_child(ico)

		btn.mouse_entered.connect(func():
			bg.add_theme_stylebox_override("panel", sb_hov)
			ico.modulate = Color(1.0, 1.0, 1.0, 1.0)
			btn.pivot_offset = btn.size * 0.5
			create_tween().tween_property(btn, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_exited.connect(func():
			bg.add_theme_stylebox_override("panel", sb_norm)
			ico.modulate = Color(0.92, 0.94, 0.98, 0.92)
			btn.pivot_offset = btn.size * 0.5
			create_tween().tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)


func _on_social_hover_enter(ctrl: Control) -> void:
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2(1.16, 1.16), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_social_hover_exit(ctrl: Control) -> void:
	var tw := create_tween()
	tw.tween_property(ctrl, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _start_login_music() -> void:
	# Crea un AudioStreamPlayer y reproduce la canción si está disponible
	if _audio_player and _login_music_playing:
		return
	if not ResourceLoader.exists(LOGIN_MUSIC_PATH):
		if DEBUG: print("LoginScreen: música no encontrada:", LOGIN_MUSIC_PATH)
		return
	var stream = load(LOGIN_MUSIC_PATH)
	if not stream:
		if DEBUG: print("LoginScreen: fallo al cargar música:", LOGIN_MUSIC_PATH)
		return

	_audio_player = AudioStreamPlayer.new()
	_audio_player.stream = stream
	# Reducir volumen por defecto para que no sea intrusiva
	_audio_player.volume_db = -6
	_audio_player.autoplay = false
	if AudioServer.get_bus_index(&"Musica") >= 0:
		_audio_player.bus = &"Musica"
	add_child(_audio_player)
	_audio_player.play()
	_login_music_playing = true


func _stop_login_music() -> void:
	if _audio_player:
		if _audio_player.playing:
			_audio_player.stop()
		_audio_player.queue_free()
		_audio_player = null
		_login_music_playing = false
