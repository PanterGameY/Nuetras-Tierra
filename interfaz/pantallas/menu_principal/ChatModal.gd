extends Control

## ChatModal.gd — Chat Global y Privado (solo amigos conectados) con estética Automotive Glassmorphism.
## Sin _process() activo y con límite de 40 burbujas en pantalla para máximo rendimiento móvil.

const FONT := preload("res://recursos/fonts/Moderniz.otf")

const C_BG_OVERLAY := Color(0.02, 0.03, 0.04, 0.78)
const C_BG_PANEL := Color(0.06, 0.07, 0.08, 0.95)
const C_BG_SIDEBAR := Color(0.08, 0.09, 0.11, 0.92)
const C_BG_CARD := Color(0.09, 0.10, 0.12, 0.90)
const C_BG_CARD_SELF := Color(0.14, 0.11, 0.07, 0.94)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_BORDER_SUBTLE := Color(0.78, 0.81, 0.85, 0.12)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.92)
const C_AMBER_BRIGHT := Color(1.0, 0.80, 0.40, 1.0)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_ONLINE := Color(0.28, 0.88, 0.54, 1.0)
const C_TEXT_MAIN := Color(0.92, 0.94, 0.96, 1.0)
const C_TEXT_MUTED := Color(0.56, 0.60, 0.66, 0.92)

const MAX_BURBUJAS_VISIBLES := 40

var _panel: PanelContainer = null
var _lbl_estado_red: Label = null
var _lbl_canal_titulo: Label = null
var _lbl_canal_sub: Label = null
var _btn_global: Button = null
var _btn_sala: Button = null
var _amigos_online_vbox: VBoxContainer = null
var _mensajes_vbox: VBoxContainer = null
var _scroll_mensajes: ScrollContainer = null
var _input_mensaje: LineEdit = null
var _btn_enviar: Button = null
var _lbl_aviso: Label = null

var _canal_actual: String = "global" # "global", "sala" o "privado"
var _amigo_destino_id: String = ""
var _amigo_destino_nombre: String = ""
var _cerrando: bool = false


func _ready() -> void:
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_construir_ui()

	var cm := get_node_or_null("/root/ChatManager")
	if cm:
		cm.estado_chat_cambiado.connect(_on_estado_chat_cambiado)
		cm.historial_global_cargado.connect(_on_historial_global_cargado)
		cm.mensaje_global_recibido.connect(_on_mensaje_global_recibido)
		if cm.has_signal("historial_sala_cargado"):
			cm.historial_sala_cargado.connect(_on_historial_sala_cargado)
		if cm.has_signal("mensaje_sala_recibido"):
			cm.mensaje_sala_recibido.connect(_on_mensaje_sala_recibido)
		cm.mensaje_privado_recibido.connect(_on_mensaje_privado_recibido)
		cm.presencia_ws_actualizada.connect(_on_presencia_actualizada)
		cm.error_chat.connect(_on_error_chat)

	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_signal("amigos_actualizados"):
		sb.amigos_actualizados.connect(func(_a, _r, _e, _ok) -> void:
			if visible:
				_renderizar_amigos_online()
		)


func abrir() -> void:
	_cerrando = false
	visible = true
	modulate.a = 0.0
	if _panel:
		_panel.pivot_offset = _panel.size * 0.5
		_panel.scale = Vector2(0.92, 0.92)
		_panel.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _panel:
		tw.tween_property(_panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_panel, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var cm := get_node_or_null("/root/ChatManager")
	if cm:
		cm.conectar_chat(true)
		cm.consultar_online()
		if cm.has_method("sincronizar_sala"):
			cm.sincronizar_sala()
		if _canal_actual == "sala" and not cm.esta_en_sala():
			_canal_actual = "global"
	var sb := get_node_or_null("/root/SupabaseManager")
	if sb and sb.has_method("obtener_amigos_y_solicitudes"):
		sb.obtener_amigos_y_solicitudes()

	_actualizar_estado_conexion()
	_actualizar_boton_sala()
	_renderizar_amigos_online()
	_renderizar_mensajes()


func abrir_chat_privado(friend_id: String, friend_name: String) -> void:
	_canal_actual = "privado"
	_amigo_destino_id = friend_id
	_amigo_destino_nombre = friend_name
	var cm := get_node_or_null("/root/ChatManager")
	if cm:
		cm.marcar_leido(friend_id)
	abrir()


func cerrar() -> void:
	if _cerrando or not visible:
		return
	_cerrando = true

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _panel:
		tw.tween_property(_panel, "scale", Vector2(0.94, 0.94), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tw.finished
	if is_instance_valid(self):
		visible = false
		_cerrando = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()


func _construir_ui() -> void:
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = C_BG_OVERLAY
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			cerrar()
	)
	add_child(overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(1100, 680)
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb_panel := _crear_estilo(C_BG_PANEL, C_BORDER_FROST, 16, 1, 16)
	sb_panel.content_margin_left = 28.0
	sb_panel.content_margin_right = 28.0
	sb_panel.content_margin_top = 22.0
	sb_panel.content_margin_bottom = 20.0
	_panel.add_theme_stylebox_override("panel", sb_panel)
	margin.add_child(_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 16)
	_panel.add_child(root_vb)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root_vb.add_child(header)

	var tit_vb := VBoxContainer.new()
	tit_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit_vb.add_theme_constant_override("separation", 2)
	header.add_child(tit_vb)

	var lbl_eye := Label.new()
	lbl_eye.text = "● RADIO DE CONDUCTORES · TIEMPO REAL"
	lbl_eye.add_theme_font_override("font", FONT)
	lbl_eye.add_theme_font_size_override("font_size", 16)
	lbl_eye.add_theme_color_override("font_color", C_AMBER)
	tit_vb.add_child(lbl_eye)

	var lbl_tit := Label.new()
	lbl_tit.text = "CHAT GLOBAL Y PRIVADO"
	lbl_tit.add_theme_font_override("font", FONT)
	lbl_tit.add_theme_font_size_override("font_size", 38)
	lbl_tit.add_theme_color_override("font_color", C_TEXT_MAIN)
	tit_vb.add_child(lbl_tit)

	var pill_estado := PanelContainer.new()
	pill_estado.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_est := _crear_estilo(Color(0.28, 0.88, 0.54, 0.12), Color(0.28, 0.88, 0.54, 0.45), 12, 1, 0)
	sb_est.content_margin_left = 18.0
	sb_est.content_margin_right = 18.0
	sb_est.content_margin_top = 12.0
	sb_est.content_margin_bottom = 12.0
	pill_estado.add_theme_stylebox_override("panel", sb_est)
	header.add_child(pill_estado)

	_lbl_estado_red = Label.new()
	_lbl_estado_red.text = "CONECTANDO..."
	_lbl_estado_red.add_theme_font_override("font", FONT)
	_lbl_estado_red.add_theme_font_size_override("font_size", 20)
	_lbl_estado_red.add_theme_color_override("font_color", C_AMBER)
	pill_estado.add_child(_lbl_estado_red)

	var btn_cerrar := _crear_boton_cockpit("CERRAR", C_CRIMSON, 175, 62, 22)
	btn_cerrar.pressed.connect(cerrar)
	header.add_child(btn_cerrar)

	var sep := HSeparator.new()
	var sb_sep := StyleBoxLine.new()
	sb_sep.color = C_BORDER_FROST
	sb_sep.thickness = 1
	sep.add_theme_stylebox_override("separator", sb_sep)
	root_vb.add_child(sep)

	# Body 2 columnas
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	root_vb.add_child(body)

	# Sidebar izquierda: Canales y Amigos conectados
	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(360, 0)
	sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb_side := _crear_estilo(C_BG_SIDEBAR, C_BORDER_FROST, 14, 1, 8)
	sb_side.content_margin_left = 16.0
	sb_side.content_margin_right = 16.0
	sb_side.content_margin_top = 16.0
	sb_side.content_margin_bottom = 16.0
	sidebar.add_theme_stylebox_override("panel", sb_side)
	body.add_child(sidebar)

	var side_vb := VBoxContainer.new()
	side_vb.add_theme_constant_override("separation", 12)
	sidebar.add_child(side_vb)

	var lbl_canales := Label.new()
	lbl_canales.text = "CANALES"
	lbl_canales.add_theme_font_override("font", FONT)
	lbl_canales.add_theme_font_size_override("font_size", 18)
	lbl_canales.add_theme_color_override("font_color", C_AMBER)
	side_vb.add_child(lbl_canales)

	_btn_global = _crear_boton_cockpit("● CHAT GLOBAL", C_AMBER, 0, 60, 22)
	_btn_global.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_global.pressed.connect(func() -> void:
		_canal_actual = "global"
		_amigo_destino_id = ""
		_amigo_destino_nombre = ""
		_actualizar_boton_sala()
		_renderizar_amigos_online()
		_renderizar_mensajes()
	)
	side_vb.add_child(_btn_global)

	_btn_sala = _crear_boton_cockpit("● SALA (NO ACTIVA)", C_ONLINE, 0, 56, 20)
	_btn_sala.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_sala.pressed.connect(func() -> void:
		var cm := get_node_or_null("/root/ChatManager")
		if not cm or not cm.esta_en_sala():
			return
		_canal_actual = "sala"
		_amigo_destino_id = ""
		_amigo_destino_nombre = ""
		if cm.has_method("marcar_sala_leida"):
			cm.marcar_sala_leida()
		_actualizar_boton_sala()
		_renderizar_amigos_online()
		_renderizar_mensajes()
	)
	side_vb.add_child(_btn_sala)

	var lbl_amigos := Label.new()
	lbl_amigos.text = "AMIGOS CONECTADOS"
	lbl_amigos.add_theme_font_override("font", FONT)
	lbl_amigos.add_theme_font_size_override("font_size", 18)
	lbl_amigos.add_theme_color_override("font_color", C_ONLINE)
	side_vb.add_child(lbl_amigos)

	var scroll_amigos := ScrollContainer.new()
	scroll_amigos.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_amigos.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_vb.add_child(scroll_amigos)

	_amigos_online_vbox = VBoxContainer.new()
	_amigos_online_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amigos_online_vbox.add_theme_constant_override("separation", 8)
	scroll_amigos.add_child(_amigos_online_vbox)

	# Panel derecho: Conversación
	var chat_panel := PanelContainer.new()
	chat_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb_chat := _crear_estilo(C_BG_CARD, C_BORDER_FROST, 14, 1, 8)
	sb_chat.content_margin_left = 20.0
	sb_chat.content_margin_right = 20.0
	sb_chat.content_margin_top = 16.0
	sb_chat.content_margin_bottom = 16.0
	chat_panel.add_theme_stylebox_override("panel", sb_chat)
	body.add_child(chat_panel)

	var chat_vb := VBoxContainer.new()
	chat_vb.add_theme_constant_override("separation", 12)
	chat_panel.add_child(chat_vb)

	var ch_head := HBoxContainer.new()
	ch_head.add_theme_constant_override("separation", 12)
	chat_vb.add_child(ch_head)

	_lbl_canal_titulo = Label.new()
	_lbl_canal_titulo.text = "CHAT GLOBAL"
	_lbl_canal_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_canal_titulo.add_theme_font_override("font", FONT)
	_lbl_canal_titulo.add_theme_font_size_override("font_size", 26)
	_lbl_canal_titulo.add_theme_color_override("font_color", C_TEXT_MAIN)
	ch_head.add_child(_lbl_canal_titulo)

	_lbl_canal_sub = Label.new()
	_lbl_canal_sub.text = "Solo jugadores conectados"
	_lbl_canal_sub.add_theme_font_override("font", FONT)
	_lbl_canal_sub.add_theme_font_size_override("font_size", 16)
	_lbl_canal_sub.add_theme_color_override("font_color", C_TEXT_MUTED)
	ch_head.add_child(_lbl_canal_sub)

	_scroll_mensajes = ScrollContainer.new()
	_scroll_mensajes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll_mensajes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_vb.add_child(_scroll_mensajes)

	_mensajes_vbox = VBoxContainer.new()
	_mensajes_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mensajes_vbox.add_theme_constant_override("separation", 10)
	_scroll_mensajes.add_child(_mensajes_vbox)

	_lbl_aviso = Label.new()
	_lbl_aviso.text = ""
	_lbl_aviso.visible = false
	_lbl_aviso.add_theme_font_override("font", FONT)
	_lbl_aviso.add_theme_font_size_override("font_size", 16)
	_lbl_aviso.add_theme_color_override("font_color", C_CRIMSON)
	chat_vb.add_child(_lbl_aviso)

	# Barra de entrada
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 12)
	chat_vb.add_child(input_row)

	_input_mensaje = LineEdit.new()
	_input_mensaje.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_mensaje.custom_minimum_size = Vector2(0, 62)
	_input_mensaje.max_length = 180
	_input_mensaje.placeholder_text = "Escribe un mensaje..."
	_input_mensaje.add_theme_font_override("font", FONT)
	_input_mensaje.add_theme_font_size_override("font_size", 22)
	_input_mensaje.add_theme_color_override("font_color", C_TEXT_MAIN)
	_input_mensaje.add_theme_color_override("font_placeholder_color", C_TEXT_MUTED)
	var sb_input := _crear_estilo(Color(0.05, 0.06, 0.08, 0.92), C_BORDER_FROST, 10, 1, 0)
	sb_input.content_margin_left = 16.0
	sb_input.content_margin_right = 16.0
	_input_mensaje.add_theme_stylebox_override("normal", sb_input)
	var sb_input_f := _crear_estilo(Color(0.07, 0.08, 0.10, 0.96), C_AMBER, 10, 1, 0)
	sb_input_f.content_margin_left = 16.0
	sb_input_f.content_margin_right = 16.0
	_input_mensaje.add_theme_stylebox_override("focus", sb_input_f)
	_input_mensaje.text_submitted.connect(func(_t: String) -> void:
		_enviar_actual()
	)
	input_row.add_child(_input_mensaje)

	_btn_enviar = _crear_boton_cockpit("ENVIAR", C_AMBER, 180, 62, 22)
	_btn_enviar.pressed.connect(_enviar_actual)
	input_row.add_child(_btn_enviar)


func _enviar_actual() -> void:
	if not _input_mensaje:
		return
	var txt := _input_mensaje.text.strip_edges()
	if txt.is_empty():
		return
	var cm := get_node_or_null("/root/ChatManager")
	if not cm:
		return

	var enviado := false
	if _canal_actual == "global":
		enviado = cm.enviar_global(txt)
	elif _canal_actual == "sala":
		enviado = cm.enviar_sala(txt)
	else:
		if _amigo_destino_id.is_empty():
			return
		enviado = cm.enviar_privado(_amigo_destino_id, txt)

	if enviado:
		_input_mensaje.text = ""
		if _lbl_aviso:
			_lbl_aviso.visible = false


func _actualizar_estado_conexion() -> void:
	var cm := get_node_or_null("/root/ChatManager")
	if not _lbl_estado_red:
		return
	if cm and cm.esta_conectado():
		_lbl_estado_red.text = "● CONECTADO"
		_lbl_estado_red.add_theme_color_override("font_color", C_ONLINE)
	else:
		_lbl_estado_red.text = "○ CONECTANDO..."
		_lbl_estado_red.add_theme_color_override("font_color", C_AMBER)


func _renderizar_amigos_online() -> void:
	if not _amigos_online_vbox:
		return
	for ch in _amigos_online_vbox.get_children():
		ch.queue_free()

	var cm := get_node_or_null("/root/ChatManager")
	if not cm:
		return

	var hay_online := false
	for amigo in cm.amigos_cache:
		if not (amigo is Dictionary):
			continue
		var fid := str(amigo.get("id", ""))
		if not cm.esta_usuario_online(fid):
			continue
		hay_online = true
		var fnombre := str(amigo.get("nombre", "Conductor"))
		var no_leidos := int(cm.no_leidos_privados.get(fid, 0))
		var activo := (_canal_actual == "privado" and _amigo_destino_id == fid)
		var etiqueta := "● %s" % fnombre
		if no_leidos > 0:
			etiqueta += " (%d)" % no_leidos
		var btn := _crear_boton_cockpit(etiqueta, C_ONLINE if not activo else C_AMBER, 0, 54, 19)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			_canal_actual = "privado"
			_amigo_destino_id = fid
			_amigo_destino_nombre = fnombre
			cm.marcar_leido(fid)
			_renderizar_amigos_online()
			_renderizar_mensajes()
		)
		_amigos_online_vbox.add_child(btn)

	if not hay_online:
		var lbl := Label.new()
		lbl.text = "Ningún amigo conectado en este momento."
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", FONT)
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", C_TEXT_MUTED)
		_amigos_online_vbox.add_child(lbl)


func _actualizar_boton_sala() -> void:
	if not _btn_sala:
		return
	var cm := get_node_or_null("/root/ChatManager")
	var en_sala: bool = cm != null and cm.has_method("esta_en_sala") and cm.esta_en_sala()
	if not en_sala:
		_btn_sala.text = "○ SALA (NO ACTIVA)"
		_btn_sala.disabled = true
		return
	_btn_sala.disabled = false
	var code: String = cm.obtener_codigo_sala() if cm.has_method("obtener_codigo_sala") else ""
	var nl: int = int(cm.no_leidos_sala) if ("no_leidos_sala" in cm) else 0
	var etiqueta := "● SALA %s" % code if not code.is_empty() else "● CHAT DE SALA"
	if nl > 0 and _canal_actual != "sala":
		etiqueta += " (%d)" % nl
	_btn_sala.text = etiqueta


func _renderizar_mensajes() -> void:
	if not _mensajes_vbox:
		return
	for ch in _mensajes_vbox.get_children():
		ch.queue_free()

	var cm := get_node_or_null("/root/ChatManager")
	if not cm:
		return

	if _canal_actual == "global":
		_lbl_canal_titulo.text = "CHAT GLOBAL"
		_lbl_canal_sub.text = "Todos los conductores conectados"
		_input_mensaje.editable = true
		_btn_enviar.disabled = false
		for m in cm.mensajes_globales:
			_agregar_burbuja(m)
	elif _canal_actual == "sala":
		var code: String = cm.obtener_codigo_sala() if cm.has_method("obtener_codigo_sala") else ""
		_lbl_canal_titulo.text = "SALA · %s" % code if not code.is_empty() else "CHAT DE SALA"
		_lbl_canal_sub.text = "Visible encima del jugador en la sala"
		var activa: bool = cm.esta_en_sala()
		_input_mensaje.editable = activa
		_btn_enviar.disabled = not activa
		if cm.has_method("marcar_sala_leida"):
			cm.marcar_sala_leida()
		for m in cm.mensajes_sala:
			_agregar_burbuja(m)
	else:
		_lbl_canal_titulo.text = "PRIVADO · %s" % _amigo_destino_nombre.to_upper()
		var online: bool = cm.esta_usuario_online(_amigo_destino_id)
		_lbl_canal_sub.text = "● EN LINEA" if online else "○ DESCONECTADO (solo lectura)"
		_input_mensaje.editable = online
		_btn_enviar.disabled = not online
		var lista: Array = cm.mensajes_privados.get(_amigo_destino_id, [])
		for m in lista:
			_agregar_burbuja(m)

	_bajar_scroll()


func _agregar_burbuja(m: Dictionary) -> void:
	if not _mensajes_vbox:
		return
	var cm := get_node_or_null("/root/ChatManager")
	var mi_id: String = cm.obtener_mi_id() if cm else ""
	var from_id := str(m.get("from_id", ""))
	var es_mio: bool = (not mi_id.is_empty() and from_id == mi_id)
	var from_name := str(m.get("from_name", "Conductor"))
	var texto := str(m.get("text", ""))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _crear_estilo(
		C_BG_CARD_SELF if es_mio else Color(0.11, 0.13, 0.16, 0.92),
		C_AMBER if es_mio else C_BORDER_SUBTLE,
		10,
		1,
		0
	)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var lbl_autor := Label.new()
	lbl_autor.text = "%s (TÚ)" % from_name if es_mio else from_name
	lbl_autor.add_theme_font_override("font", FONT)
	lbl_autor.add_theme_font_size_override("font_size", 15)
	lbl_autor.add_theme_color_override("font_color", C_AMBER_BRIGHT if es_mio else C_ONLINE)
	vb.add_child(lbl_autor)

	var lbl_msg := Label.new()
	lbl_msg.text = texto
	lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_msg.add_theme_font_override("font", FONT)
	lbl_msg.add_theme_font_size_override("font_size", 21)
	lbl_msg.add_theme_color_override("font_color", C_TEXT_MAIN)
	vb.add_child(lbl_msg)

	_mensajes_vbox.add_child(card)
	while _mensajes_vbox.get_child_count() > MAX_BURBUJAS_VISIBLES:
		var vieja := _mensajes_vbox.get_child(0)
		_mensajes_vbox.remove_child(vieja)
		vieja.queue_free()


func _bajar_scroll() -> void:
	if not _scroll_mensajes:
		return
	await get_tree().process_frame
	if is_instance_valid(_scroll_mensajes):
		_scroll_mensajes.scroll_vertical = int(_scroll_mensajes.get_v_scroll_bar().max_value)


func _on_estado_chat_cambiado(conectado: bool) -> void:
	if visible:
		_actualizar_estado_conexion()
		if conectado and _lbl_aviso:
			_lbl_aviso.visible = false
		if conectado:
			_renderizar_amigos_online()


func _on_historial_global_cargado(_mensajes: Array) -> void:
	if visible and _canal_actual == "global":
		_renderizar_mensajes()


func _on_mensaje_global_recibido(msg: Dictionary) -> void:
	if visible and _canal_actual == "global":
		_agregar_burbuja(msg)
		_bajar_scroll()


func _on_historial_sala_cargado(_mensajes: Array) -> void:
	if visible:
		_actualizar_boton_sala()
		if _canal_actual == "sala":
			_renderizar_mensajes()


func _on_mensaje_sala_recibido(msg: Dictionary) -> void:
	if not visible:
		return
	if _canal_actual == "sala":
		var cm := get_node_or_null("/root/ChatManager")
		if cm and cm.has_method("marcar_sala_leida"):
			cm.marcar_sala_leida()
		_agregar_burbuja(msg)
		_bajar_scroll()
	else:
		_actualizar_boton_sala()


func _on_mensaje_privado_recibido(peer_id: String, msg: Dictionary) -> void:
	if not visible:
		return
	if _canal_actual == "privado" and _amigo_destino_id == peer_id:
		var cm := get_node_or_null("/root/ChatManager")
		if cm:
			cm.marcar_leido(peer_id)
		_agregar_burbuja(msg)
		_bajar_scroll()
	else:
		_renderizar_amigos_online()


func _on_presencia_actualizada() -> void:
	if not visible:
		return
	_renderizar_amigos_online()
	if _canal_actual == "privado" and not _amigo_destino_id.is_empty():
		var cm := get_node_or_null("/root/ChatManager")
		var online: bool = cm.esta_usuario_online(_amigo_destino_id) if cm else false
		_lbl_canal_sub.text = "● EN LINEA" if online else "○ DESCONECTADO (solo lectura)"
		_input_mensaje.editable = online
		_btn_enviar.disabled = not online


func _on_error_chat(mensaje: String) -> void:
	if visible and _lbl_aviso:
		_lbl_aviso.text = mensaje
		_lbl_aviso.visible = true


func _crear_estilo(bg: Color, border: Color, radius: int, border_w: int, shadow: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.40)
		sb.shadow_size = shadow
	return sb


func _crear_boton_cockpit(texto: String, acento: Color, ancho: float, alto: float, font_sz: int) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(ancho, alto)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", C_TEXT_MAIN)
	btn.add_theme_color_override("font_hover_color", C_AMBER_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

	var sb_n := _crear_estilo(Color(0.08, 0.09, 0.11, 0.85), Color(acento.r, acento.g, acento.b, 0.45), 10, 1, 4)
	var sb_h := _crear_estilo(Color(acento.r, acento.g, acento.b, 0.18), acento, 10, 1, 5)
	var sb_p := _crear_estilo(Color(acento.r, acento.g, acento.b, 0.36), acento, 10, 2, 2)
	for s in [sb_n, sb_h, sb_p]:
		s.content_margin_left = 14.0
		s.content_margin_right = 14.0
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	return btn
