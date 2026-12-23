extends CanvasLayer
class_name TutorialMenuPrincipal

# ═══════════════════════════════════════════════════════════════════════
# TutorialMenuPrincipal.gd — Onboarding Inicial del Menu Principal
# ═══════════════════════════════════════════════════════════════════════
# 1. Pregunta el nombre de usuario en el primer inicio.
# 2. Recorre brevemente los elementos clave del Main Menu con foco visual
#    (recorte oscuro + marco ambar) y tarjeta Glassmorphism.
# 3. Incluye boton SALTAR (VER ANUNCIO) conectado a GestorAnuncios.
# ═══════════════════════════════════════════════════════════════════════

signal onboarding_finalizado

const FONT := preload("res://recursos/fonts/Moderniz.otf")

const C_GLASS := Color(0.06, 0.07, 0.08, 0.94)
const C_CARD := Color(0.09, 0.10, 0.12, 0.92)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.25)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.95)
const C_AMBER_HOVER := Color(1.0, 0.80, 0.40, 1.0)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_DIM := Color(0.02, 0.03, 0.04, 0.74)
const C_TEXT := Color(0.94, 0.95, 0.97, 0.98)
const C_MUTED := Color(0.68, 0.72, 0.78, 0.92)

var _pasos: Array = []
var _indice: int = 0
var _esperando_anuncio: bool = false

var _root: Control = null
var _dim_top: ColorRect = null
var _dim_bottom: ColorRect = null
var _dim_left: ColorRect = null
var _dim_right: ColorRect = null
var _dim_full: ColorRect = null
var _marco_foco: Panel = null

var _card_nombre: PanelContainer = null
var _input_nombre: LineEdit = null
var _lbl_error_nombre: Label = null

var _card_paso: PanelContainer = null
var _lbl_contador: Label = null
var _lbl_titulo: Label = null
var _lbl_desc: Label = null
var _btn_saltar: Button = null
var _btn_siguiente: Button = null
var _lbl_estado_anuncio: Label = null

var _pulse_tween: Tween = null


func iniciar(pasos: Array) -> void:
	layer = 120
	_pasos.clear()
	for p in pasos:
		if p is Dictionary:
			var ctrl := p.get("control") as Control
			if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
				_pasos.append(p)
	_construir_ui()
	_mostrar_pantalla_nombre()


func _construir_ui() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Fondo completo para la pantalla de nombre de usuario
	_dim_full = ColorRect.new()
	_dim_full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim_full.color = C_DIM
	_dim_full.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dim_full)

	# 4 paneles oscuros para formar el recorte de spotlight alrededor de cada boton
	_dim_top = _crear_dim_rect()
	_dim_bottom = _crear_dim_rect()
	_dim_left = _crear_dim_rect()
	_dim_right = _crear_dim_rect()

	_marco_foco = Panel.new()
	_marco_foco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco_foco.visible = false
	var sb_foco := StyleBoxFlat.new()
	sb_foco.bg_color = Color(0, 0, 0, 0)
	sb_foco.border_color = C_AMBER_HOVER
	sb_foco.set_border_width_all(3)
	sb_foco.set_corner_radius_all(12)
	sb_foco.shadow_color = Color(0.88, 0.68, 0.28, 0.48)
	sb_foco.shadow_size = 10
	_marco_foco.add_theme_stylebox_override("panel", sb_foco)
	_root.add_child(_marco_foco)

	_construir_card_nombre()
	_construir_card_paso()


func _crear_dim_rect() -> ColorRect:
	var r := ColorRect.new()
	r.color = C_DIM
	r.visible = false
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(r)
	return r


func _estilo_panel(bg: Color, border: Color, radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.58)
	sb.shadow_size = 18
	sb.set_content_margin_all(28)
	return sb


func _estilo_boton(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


func _construir_card_nombre() -> void:
	_card_nombre = PanelContainer.new()
	_card_nombre.custom_minimum_size = Vector2(760, 0)
	_card_nombre.add_theme_stylebox_override("panel", _estilo_panel(C_GLASS, C_AMBER, 18))
	_root.add_child(_card_nombre)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_card_nombre.add_child(vb)

	var eyebrow := Label.new()
	eyebrow.text = "PRIMER INICIO · NUESTRA TIERRA"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_override("font", FONT)
	eyebrow.add_theme_font_size_override("font_size", 16)
	eyebrow.add_theme_color_override("font_color", C_AMBER)
	vb.add_child(eyebrow)

	var titulo := Label.new()
	titulo.text = "COMO TE LLAMARAS EN LA RUTA?"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titulo.add_theme_font_override("font", FONT)
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(titulo)

	var desc := Label.new()
	desc.text = "ELIGE TU NOMBRE DE USUARIO. ASI TE VERAN LOS DEMAS CONDUCTORES EN CONVOY ONLINE."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_override("font", FONT)
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", C_MUTED)
	vb.add_child(desc)

	_input_nombre = LineEdit.new()
	_input_nombre.placeholder_text = "EJ: JUAN_CAMIONERO"
	_input_nombre.max_length = 20
	_input_nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_input_nombre.custom_minimum_size = Vector2(0, 68)
	_input_nombre.add_theme_font_override("font", FONT)
	_input_nombre.add_theme_font_size_override("font_size", 26)
	_input_nombre.add_theme_color_override("font_color", C_TEXT)
	_input_nombre.add_theme_color_override("placeholder_color", Color(0.55, 0.58, 0.64, 0.72))
	var sb_in := _estilo_panel(C_CARD, C_BORDER_FROST, 12)
	sb_in.set_content_margin_all(14)
	var sb_in_f := sb_in.duplicate() as StyleBoxFlat
	sb_in_f.border_color = C_AMBER
	sb_in_f.set_border_width_all(2)
	_input_nombre.add_theme_stylebox_override("normal", sb_in)
	_input_nombre.add_theme_stylebox_override("focus", sb_in_f)
	_input_nombre.text_submitted.connect(func(_t): _on_confirmar_nombre())
	vb.add_child(_input_nombre)

	var du := get_node_or_null("/root/DatosUsuario")
	if du and "nombre_usuario" in du:
		var actual := str(du.nombre_usuario).strip_edges()
		var up := actual.to_upper()
		if not actual.is_empty() and not up.begins_with("INVITADO") and not up.begins_with("COND_"):
			_input_nombre.text = actual

	_lbl_error_nombre = Label.new()
	_lbl_error_nombre.text = ""
	_lbl_error_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_error_nombre.add_theme_font_override("font", FONT)
	_lbl_error_nombre.add_theme_font_size_override("font_size", 16)
	_lbl_error_nombre.add_theme_color_override("font_color", C_CRIMSON)
	_lbl_error_nombre.visible = false
	vb.add_child(_lbl_error_nombre)

	var btn_ok := Button.new()
	btn_ok.text = "CONTINUAR"
	btn_ok.custom_minimum_size = Vector2(320, 66)
	btn_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_ok.focus_mode = Control.FOCUS_NONE
	btn_ok.add_theme_font_override("font", FONT)
	btn_ok.add_theme_font_size_override("font_size", 24)
	btn_ok.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03, 1.0))
	btn_ok.add_theme_stylebox_override("normal", _estilo_boton(C_AMBER, C_AMBER_HOVER, 12))
	btn_ok.add_theme_stylebox_override("hover", _estilo_boton(C_AMBER_HOVER, C_AMBER_HOVER, 12))
	btn_ok.add_theme_stylebox_override("pressed", _estilo_boton(C_AMBER, C_AMBER, 12))
	btn_ok.pressed.connect(_on_confirmar_nombre)
	vb.add_child(btn_ok)


func _construir_card_paso() -> void:
	_card_paso = PanelContainer.new()
	_card_paso.custom_minimum_size = Vector2(600, 0)
	_card_paso.visible = false
	_card_paso.add_theme_stylebox_override("panel", _estilo_panel(C_GLASS, C_BORDER_FROST, 16))
	_root.add_child(_card_paso)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_card_paso.add_child(vb)

	var htop := HBoxContainer.new()
	vb.add_child(htop)

	_lbl_contador = Label.new()
	_lbl_contador.text = "1 / 1"
	_lbl_contador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_contador.add_theme_font_override("font", FONT)
	_lbl_contador.add_theme_font_size_override("font_size", 16)
	_lbl_contador.add_theme_color_override("font_color", C_AMBER)
	htop.add_child(_lbl_contador)

	var badge := Label.new()
	badge.text = "GUIA RAPIDA"
	badge.add_theme_font_override("font", FONT)
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_color", C_MUTED)
	htop.add_child(badge)

	_lbl_titulo = Label.new()
	_lbl_titulo.text = ""
	_lbl_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_titulo.add_theme_font_override("font", FONT)
	_lbl_titulo.add_theme_font_size_override("font_size", 30)
	_lbl_titulo.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(_lbl_titulo)

	_lbl_desc = Label.new()
	_lbl_desc.text = ""
	_lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_desc.add_theme_font_override("font", FONT)
	_lbl_desc.add_theme_font_size_override("font_size", 20)
	_lbl_desc.add_theme_color_override("font_color", C_MUTED)
	vb.add_child(_lbl_desc)

	_lbl_estado_anuncio = Label.new()
	_lbl_estado_anuncio.text = ""
	_lbl_estado_anuncio.visible = false
	_lbl_estado_anuncio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_estado_anuncio.add_theme_font_override("font", FONT)
	_lbl_estado_anuncio.add_theme_font_size_override("font_size", 15)
	_lbl_estado_anuncio.add_theme_color_override("font_color", C_CRIMSON)
	vb.add_child(_lbl_estado_anuncio)

	var hbtns := HBoxContainer.new()
	hbtns.add_theme_constant_override("separation", 14)
	vb.add_child(hbtns)

	_btn_saltar = Button.new()
	_btn_saltar.text = "SALTAR (VER ANUNCIO)"
	_btn_saltar.custom_minimum_size = Vector2(0, 60)
	_btn_saltar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_saltar.focus_mode = Control.FOCUS_NONE
	_btn_saltar.add_theme_font_override("font", FONT)
	_btn_saltar.add_theme_font_size_override("font_size", 16)
	_btn_saltar.add_theme_color_override("font_color", C_TEXT)
	_btn_saltar.add_theme_stylebox_override("normal", _estilo_boton(Color(0.08, 0.09, 0.11, 0.85), C_BORDER_FROST, 10))
	_btn_saltar.add_theme_stylebox_override("hover", _estilo_boton(Color(0.14, 0.16, 0.19, 0.94), C_AMBER, 10))
	_btn_saltar.add_theme_stylebox_override("pressed", _estilo_boton(Color(0.20, 0.12, 0.12, 0.95), C_CRIMSON, 10))
	_btn_saltar.pressed.connect(_on_saltar_con_anuncio)
	hbtns.add_child(_btn_saltar)

	_btn_siguiente = Button.new()
	_btn_siguiente.text = "SIGUIENTE"
	_btn_siguiente.custom_minimum_size = Vector2(210, 60)
	_btn_siguiente.focus_mode = Control.FOCUS_NONE
	_btn_siguiente.add_theme_font_override("font", FONT)
	_btn_siguiente.add_theme_font_size_override("font_size", 20)
	_btn_siguiente.add_theme_color_override("font_color", Color(0.08, 0.06, 0.03, 1.0))
	_btn_siguiente.add_theme_stylebox_override("normal", _estilo_boton(C_AMBER, C_AMBER_HOVER, 10))
	_btn_siguiente.add_theme_stylebox_override("hover", _estilo_boton(C_AMBER_HOVER, C_AMBER_HOVER, 10))
	_btn_siguiente.add_theme_stylebox_override("pressed", _estilo_boton(C_AMBER, C_AMBER, 10))
	_btn_siguiente.pressed.connect(_on_siguiente_paso)
	hbtns.add_child(_btn_siguiente)


func _mostrar_pantalla_nombre() -> void:
	_dim_full.visible = true
	_card_nombre.visible = true
	_card_paso.visible = false
	_marco_foco.visible = false
	_ocultar_dims_spotlight()

	await get_tree().process_frame
	var vp := get_viewport().get_visible_rect().size
	_card_nombre.reset_size()
	var sz := _card_nombre.size
	_card_nombre.position = (vp - sz) * 0.5
	_card_nombre.pivot_offset = sz * 0.5
	_card_nombre.scale = Vector2(0.92, 0.92)
	_card_nombre.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_card_nombre, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_nombre, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_confirmar_nombre() -> void:
	var nombre := _input_nombre.text.strip_edges()
	if nombre.length() < 3:
		_lbl_error_nombre.text = "ESCRIBE AL MENOS 3 CARACTERES."
		_lbl_error_nombre.visible = true
		return
	_lbl_error_nombre.visible = false

	var du := get_node_or_null("/root/DatosUsuario")
	if du and du.has_method("set_nombre_usuario"):
		du.set_nombre_usuario(nombre, true)

	if _pasos.is_empty():
		_finalizar_onboarding()
		return

	_card_nombre.visible = false
	_dim_full.visible = false
	_indice = 0
	_mostrar_paso_actual()


func _ocultar_dims_spotlight() -> void:
	for r in [_dim_top, _dim_bottom, _dim_left, _dim_right]:
		if is_instance_valid(r):
			r.visible = false


func _mostrar_paso_actual() -> void:
	if _indice < 0 or _indice >= _pasos.size():
		_finalizar_onboarding()
		return

	var paso: Dictionary = _pasos[_indice]
	var ctrl := paso.get("control") as Control
	if not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
		_indice += 1
		_mostrar_paso_actual()
		return

	_lbl_contador.text = "%d / %d" % [_indice + 1, _pasos.size()]
	_lbl_titulo.text = str(paso.get("titulo", "")).to_upper()
	_lbl_desc.text = str(paso.get("descripcion", "")).to_upper()
	_btn_siguiente.text = "EMPEZAR" if _indice == _pasos.size() - 1 else "SIGUIENTE"
	_lbl_estado_anuncio.visible = false

	var vp := get_viewport().get_visible_rect().size
	var r := ctrl.get_global_rect().grow(10.0)
	r.position.x = maxf(0.0, r.position.x)
	r.position.y = maxf(0.0, r.position.y)
	r.end.x = minf(vp.x, r.end.x)
	r.end.y = minf(vp.y, r.end.y)

	# Recorte oscuro alrededor del control enfocado
	_dim_top.visible = true
	_dim_top.position = Vector2.ZERO
	_dim_top.size = Vector2(vp.x, r.position.y)

	_dim_bottom.visible = true
	_dim_bottom.position = Vector2(0.0, r.end.y)
	_dim_bottom.size = Vector2(vp.x, maxf(0.0, vp.y - r.end.y))

	_dim_left.visible = true
	_dim_left.position = Vector2(0.0, r.position.y)
	_dim_left.size = Vector2(r.position.x, r.size.y)

	_dim_right.visible = true
	_dim_right.position = Vector2(r.end.x, r.position.y)
	_dim_right.size = Vector2(maxf(0.0, vp.x - r.end.x), r.size.y)

	_marco_foco.visible = true
	_marco_foco.position = r.position
	_marco_foco.size = r.size

	if is_instance_valid(_pulse_tween):
		_pulse_tween.kill()
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_marco_foco, "modulate:a", 0.55, 0.55).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(_marco_foco, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)

	_card_paso.visible = true
	await get_tree().process_frame
	_card_paso.reset_size()
	var csz := _card_paso.size
	var pos := Vector2.ZERO
	var margen := 28.0

	# Posicion inteligente para no tapar nunca el control destacado
	if r.end.y > vp.y - 240.0:
		# Dock inferior -> tarjeta arriba
		pos = Vector2(r.get_center().x - csz.x * 0.5, r.position.y - csz.y - margen)
	elif r.position.y < 140.0 and r.size.x > 260.0:
		# Barra superior -> tarjeta debajo
		pos = Vector2(r.get_center().x - csz.x * 0.5, r.end.y + margen)
	elif r.get_center().x < vp.x * 0.5:
		# Lado izquierdo -> tarjeta a la derecha
		pos = Vector2(r.end.x + margen, r.get_center().y - csz.y * 0.5)
	else:
		# Lado derecho -> tarjeta a la izquierda
		pos = Vector2(r.position.x - csz.x - margen, r.get_center().y - csz.y * 0.5)

	pos.x = clampf(pos.x, 24.0, maxf(24.0, vp.x - csz.x - 24.0))
	pos.y = clampf(pos.y, 24.0, maxf(24.0, vp.y - csz.y - 24.0))
	_card_paso.position = pos
	_card_paso.pivot_offset = csz * 0.5
	_card_paso.scale = Vector2(0.94, 0.94)
	_card_paso.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_card_paso, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_paso, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _on_siguiente_paso() -> void:
	if _esperando_anuncio:
		return
	_indice += 1
	_mostrar_paso_actual()


func _on_saltar_con_anuncio() -> void:
	if _esperando_anuncio:
		return
	var ga := get_node_or_null("/root/GestorAnuncios")
	if not ga or not ga.has_method("mostrar_recompensado"):
		_lbl_estado_anuncio.text = "ANUNCIO NO DISPONIBLE EN ESTE MOMENTO."
		_lbl_estado_anuncio.visible = true
		return

	_esperando_anuncio = true
	_btn_saltar.disabled = true
	_btn_siguiente.disabled = true
	_btn_saltar.text = "CARGANDO ANUNCIO..."
	_lbl_estado_anuncio.visible = false

	_desconectar_anuncios()
	if ga.has_signal("recompensa_obtenida"):
		ga.connect("recompensa_obtenida", _on_anuncio_completado, CONNECT_ONE_SHOT)
	if ga.has_signal("anuncio_fallido"):
		ga.connect("anuncio_fallido", _on_anuncio_fallido, CONNECT_ONE_SHOT)
	ga.call("mostrar_recompensado")


func _desconectar_anuncios() -> void:
	var ga := get_node_or_null("/root/GestorAnuncios")
	if not ga:
		return
	if ga.has_signal("recompensa_obtenida") and ga.is_connected("recompensa_obtenida", _on_anuncio_completado):
		ga.disconnect("recompensa_obtenida", _on_anuncio_completado)
	if ga.has_signal("anuncio_fallido") and ga.is_connected("anuncio_fallido", _on_anuncio_fallido):
		ga.disconnect("anuncio_fallido", _on_anuncio_fallido)


func _on_anuncio_completado(_cantidad: int, _tipo: String) -> void:
	_esperando_anuncio = false
	_desconectar_anuncios()
	_finalizar_onboarding()


func _on_anuncio_fallido(_formato: String, _mensaje: String) -> void:
	_esperando_anuncio = false
	_desconectar_anuncios()
	_btn_saltar.disabled = false
	_btn_siguiente.disabled = false
	_btn_saltar.text = "SALTAR (VER ANUNCIO)"
	_lbl_estado_anuncio.text = "NO SE PUDO CARGAR EL ANUNCIO. INTENTA DE NUEVO O CONTINUA LA GUIA."
	_lbl_estado_anuncio.visible = true


func _finalizar_onboarding() -> void:
	_desconectar_anuncios()
	if is_instance_valid(_pulse_tween):
		_pulse_tween.kill()
	var du := get_node_or_null("/root/DatosUsuario")
	if du and "onboarding_menu_completado" in du:
		du.onboarding_menu_completado = true
		if du.has_method("save_local"):
			du.save_local(true)
	onboarding_finalizado.emit()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(queue_free)
