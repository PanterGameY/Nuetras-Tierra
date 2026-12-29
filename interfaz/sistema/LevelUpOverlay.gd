class_name LevelUpOverlay
extends CanvasLayer

# ==============================================================================
# LEVEL_UP_OVERLAY.GD - Animación de Subida de Nivel (Automotive Glassmorphism)
# ==============================================================================

const FONT_MODERNIZ := preload("res://recursos/fonts/Moderniz.otf")
const FONT_CREATO_MED := preload("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf")
const ICO_DINERO := preload("res://recursos/iconos_tienda/icono_billetes.png")
const ICO_ESMERALDA := preload("res://recursos/iconos_tienda/esm_50.png")
const SFX_LEVEL_UP := "res://recursos/efectos/level_up.mp3"
const SFX_MONEY := "res://recursos/efectos/money.mp3"

var _nivel_anterior: int = 1
var _nivel_nuevo: int = 2
var _exp_actual: float = 0.0
var _req_siguiente: float = 100.0
var _prem_dinero: float = 0.0
var _prem_esmeraldas: int = 0
var _cerrando: bool = false


static func mostrar(
	tree: SceneTree,
	nivel_anterior: int,
	nivel_nuevo: int,
	xp_actual: int,
	req_siguiente: int,
	prem_esm: int,
	prem_mon: int
) -> CanvasLayer:
	if tree == null or tree.root == null:
		return null
	var parent: Node = tree.root
	var existente := parent.get_node_or_null("LevelUpOverlay")
	if existente:
		existente.queue_free()

	var overlay := LevelUpOverlay.new()
	overlay.name = "LevelUpOverlay"
	overlay._nivel_anterior = nivel_anterior
	overlay._nivel_nuevo = nivel_nuevo
	overlay._exp_actual = float(xp_actual)
	overlay._req_siguiente = maxf(1.0, float(req_siguiente))
	overlay._prem_esmeraldas = prem_esm
	overlay._prem_dinero = float(prem_mon)
	parent.add_child(overlay)
	return overlay


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_y_animar()


func _construir_y_animar() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.04, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.modulate.a = 0.0
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1140, 0)
	var sb_card := StyleBoxFlat.new()
	sb_card.bg_color = Color(0.06, 0.07, 0.08, 0.95)
	sb_card.set_border_width_all(1)
	sb_card.border_color = Color(0.88, 0.68, 0.28, 0.45)
	sb_card.set_corner_radius_all(22)
	sb_card.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	sb_card.shadow_size = 36
	sb_card.shadow_offset = Vector2(0, 14)
	sb_card.content_margin_left = 64.0
	sb_card.content_margin_right = 64.0
	sb_card.content_margin_top = 42.0
	sb_card.content_margin_bottom = 46.0
	card.add_theme_stylebox_override("panel", sb_card)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 24)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	# --- PILL SUPERIOR ---
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb_pill := StyleBoxFlat.new()
	sb_pill.bg_color = Color(0.88, 0.68, 0.28, 0.14)
	sb_pill.set_border_width_all(1)
	sb_pill.border_color = Color(0.88, 0.68, 0.28, 0.40)
	sb_pill.set_corner_radius_all(20)
	sb_pill.content_margin_left = 22.0
	sb_pill.content_margin_right = 22.0
	sb_pill.content_margin_top = 8.0
	sb_pill.content_margin_bottom = 8.0
	pill.add_theme_stylebox_override("panel", sb_pill)
	vbox.add_child(pill)

	var lbl_pill := Label.new()
	lbl_pill.text = "ASCENSO DE CONDUCTOR"
	lbl_pill.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_pill.add_theme_font_size_override("font_size", 16)
	lbl_pill.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	pill.add_child(lbl_pill)

	# --- ANILLO PULSANTE CON ESCUDO + NIVEL ANIMADO ---
	var ring_wrap := Control.new()
	ring_wrap.custom_minimum_size = Vector2(240, 240)
	ring_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(ring_wrap)

	var ring_outer := Panel.new()
	ring_outer.custom_minimum_size = Vector2(240, 240)
	ring_outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb_outer := StyleBoxFlat.new()
	sb_outer.bg_color = Color(0.88, 0.68, 0.28, 0.16)
	sb_outer.set_border_width_all(1)
	sb_outer.border_color = Color(0.88, 0.68, 0.28, 0.42)
	sb_outer.set_corner_radius_all(120)
	sb_outer.shadow_size = 28
	sb_outer.shadow_color = Color(0.88, 0.68, 0.28, 0.28)
	ring_outer.add_theme_stylebox_override("panel", sb_outer)
	ring_wrap.add_child(ring_outer)

	var badge := Panel.new()
	badge.custom_minimum_size = Vector2(212, 212)
	badge.position = Vector2(14, 14)
	var sb_badge := StyleBoxFlat.new()
	sb_badge.bg_color = Color(0.10, 0.11, 0.14, 0.98)
	sb_badge.set_border_width_all(1)
	sb_badge.border_color = Color(0.78, 0.81, 0.85, 0.22)
	sb_badge.set_corner_radius_all(106)
	badge.add_theme_stylebox_override("panel", sb_badge)
	ring_wrap.add_child(badge)

	var badge_vbox := VBoxContainer.new()
	badge_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	badge_vbox.add_theme_constant_override("separation", 4)
	badge.add_child(badge_vbox)

	var escudo_rect := TextureRect.new()
	escudo_rect.custom_minimum_size = Vector2(80, 80)
	escudo_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	escudo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	escudo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	escudo_rect.texture = RangoConductor.obtener_textura_escudo(_nivel_anterior)
	badge_vbox.add_child(escudo_rect)

	var num_slot := Control.new()
	num_slot.custom_minimum_size = Vector2(180, 68)
	num_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	num_slot.clip_contents = true
	badge_vbox.add_child(num_slot)

	var lbl_num_old := Label.new()
	lbl_num_old.text = str(_nivel_anterior)
	lbl_num_old.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_num_old.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_num_old.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_num_old.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_num_old.add_theme_font_size_override("font_size", 56)
	lbl_num_old.add_theme_color_override("font_color", Color(0.88, 0.90, 0.93, 0.95))
	num_slot.add_child(lbl_num_old)

	var lbl_num_new := Label.new()
	lbl_num_new.text = str(_nivel_nuevo)
	lbl_num_new.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl_num_new.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_num_new.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_num_new.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_num_new.add_theme_font_size_override("font_size", 56)
	lbl_num_new.add_theme_color_override("font_color", Color(0.96, 0.80, 0.40, 1.0))
	lbl_num_new.modulate.a = 0.0
	lbl_num_new.scale = Vector2(1.35, 1.35)
	num_slot.add_child(lbl_num_new)

	# --- TITULO Y RANGO ---
	var txt_col := VBoxContainer.new()
	txt_col.add_theme_constant_override("separation", 6)
	txt_col.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(txt_col)

	var lbl_titulo := Label.new()
	lbl_titulo.text = "NIVEL %d" % _nivel_anterior
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_titulo.add_theme_font_size_override("font_size", 44)
	lbl_titulo.add_theme_color_override("font_color", Color(0.88, 0.90, 0.93, 0.98))
	txt_col.add_child(lbl_titulo)

	var rango_ini: Dictionary = RangoConductor.obtener_rango(_nivel_anterior)
	var lbl_rango := Label.new()
	lbl_rango.text = str(rango_ini.get("nombre", "CONDUCTOR")).to_upper()
	lbl_rango.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_rango.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_rango.add_theme_font_size_override("font_size", 20)
	lbl_rango.add_theme_color_override("font_color", rango_ini.get("color", Color(0.88, 0.68, 0.28, 0.92)))
	txt_col.add_child(lbl_rango)

	# --- BARRA DE PROGRESO ---
	var prog_col := VBoxContainer.new()
	prog_col.add_theme_constant_override("separation", 8)
	vbox.add_child(prog_col)

	var lbl_xp := Label.new()
	lbl_xp.text = "COMPLETANDO EXPERIENCIA..."
	lbl_xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_xp.add_theme_font_override("font", FONT_CREATO_MED)
	lbl_xp.add_theme_font_size_override("font_size", 20)
	lbl_xp.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86, 0.90))
	prog_col.add_child(lbl_xp)

	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(780, 22)
	barra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	barra.show_percentage = false
	barra.max_value = 100.0
	barra.value = 0.0
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.04, 0.05, 0.07, 0.88)
	sb_bg.set_border_width_all(1)
	sb_bg.border_color = Color(0.78, 0.81, 0.85, 0.16)
	sb_bg.set_corner_radius_all(11)
	barra.add_theme_stylebox_override("background", sb_bg)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(11)
	barra.add_theme_stylebox_override("fill", sb_fill)
	prog_col.add_child(barra)

	# --- RECOMPENSAS ---
	var hbox_premios := HBoxContainer.new()
	hbox_premios.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_premios.add_theme_constant_override("separation", 20)
	hbox_premios.visible = false
	vbox.add_child(hbox_premios)

	var chips_creados: Array[Control] = []
	if _prem_dinero > 0.0:
		var c_din := _crear_chip_premio(
			ICO_DINERO,
			"+$ " + _formatear_miles(int(_prem_dinero)),
			Color(0.98, 0.86, 0.45, 1.0),
			Color(0.88, 0.68, 0.28, 0.85),
			Color(0.16, 0.14, 0.08, 0.95)
		)
		c_din.modulate.a = 0.0
		hbox_premios.add_child(c_din)
		chips_creados.append(c_din)
	if _prem_esmeraldas > 0:
		var c_esm := _crear_chip_premio(
			ICO_ESMERALDA,
			"+%d ESMERALDAS" % _prem_esmeraldas,
			Color(0.38, 0.96, 0.70, 1.0),
			Color(0.24, 0.92, 0.62, 0.85),
			Color(0.06, 0.18, 0.14, 0.95)
		)
		c_esm.modulate.a = 0.0
		hbox_premios.add_child(c_esm)
		chips_creados.append(c_esm)

	# --- BOTÓN CONTINUAR ---
	var btn_cont := Button.new()
	btn_cont.text = "CONTINUAR"
	btn_cont.custom_minimum_size = Vector2(380, 74)
	btn_cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_cont.focus_mode = Control.FOCUS_NONE
	btn_cont.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_cont.add_theme_font_override("font", FONT_MODERNIZ)
	btn_cont.add_theme_font_size_override("font_size", 24)
	btn_cont.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
	var sb_btn := StyleBoxFlat.new()
	sb_btn.bg_color = Color(0.88, 0.68, 0.28, 0.96)
	sb_btn.set_border_width_all(1)
	sb_btn.border_color = Color(1.0, 0.90, 0.60, 0.90)
	sb_btn.set_corner_radius_all(12)
	sb_btn.shadow_color = Color(0.88, 0.68, 0.28, 0.30)
	sb_btn.shadow_size = 10
	btn_cont.add_theme_stylebox_override("normal", sb_btn)
	var sb_btn_h := sb_btn.duplicate() as StyleBoxFlat
	sb_btn_h.bg_color = Color(0.96, 0.78, 0.36, 1.0)
	btn_cont.add_theme_stylebox_override("hover", sb_btn_h)
	btn_cont.add_theme_stylebox_override("pressed", sb_btn_h)
	btn_cont.visible = false
	btn_cont.modulate.a = 0.0
	btn_cont.pressed.connect(func(): _cerrar(backdrop))
	vbox.add_child(btn_cont)

	# --- ENTRADA SUAVE DE TARJETA ---
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.92, 0.92)
	card.modulate.a = 0.0
	var tw_in := create_tween().set_parallel(true)
	tw_in.tween_property(backdrop, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(card, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(card, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Pulso del anillo exterior
	var tw_pulse := create_tween().set_loops()
	tw_pulse.tween_property(ring_outer, "modulate:a", 0.45, 0.70).set_trans(Tween.TRANS_SINE)
	tw_pulse.tween_property(ring_outer, "modulate:a", 1.0, 0.70).set_trans(Tween.TRANS_SINE)

	# --- FASE 1: LLENAR BARRA AL 100% ---
	var tw_bar := create_tween()
	tw_bar.tween_property(barra, "value", 100.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw_bar.finished
	if not is_instance_valid(self):
		return

	# --- FASE 2: SUBIDA DE NIVEL (FLASH + CAMBIO DE NÚMERO + SONIDO) ---
	tw_pulse.kill()
	ring_outer.modulate.a = 1.0
	_reproducir_sonido_level_up()

	sb_outer.bg_color = Color(0.96, 0.78, 0.36, 0.32)
	sb_outer.border_color = Color(1.0, 0.88, 0.52, 0.95)
	sb_card.border_color = Color(1.0, 0.85, 0.45, 0.90)

	ring_wrap.pivot_offset = ring_wrap.size * 0.5
	var tw_pop := create_tween()
	tw_pop.tween_property(ring_wrap, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_pop.tween_property(ring_wrap, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	lbl_num_new.pivot_offset = lbl_num_new.size * 0.5
	var tw_swap := create_tween().set_parallel(true)
	tw_swap.tween_property(lbl_num_old, "position:y", lbl_num_old.position.y - 44.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw_swap.tween_property(lbl_num_old, "modulate:a", 0.0, 0.20)
	tw_swap.tween_property(lbl_num_new, "modulate:a", 1.0, 0.24).set_delay(0.10)
	tw_swap.tween_property(lbl_num_new, "scale", Vector2.ONE, 0.38).set_delay(0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	escudo_rect.pivot_offset = escudo_rect.size * 0.5
	escudo_rect.texture = RangoConductor.obtener_textura_escudo(_nivel_nuevo)
	escudo_rect.scale = Vector2(0.70, 0.70)
	create_tween().tween_property(escudo_rect, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	lbl_titulo.text = "¡NIVEL %d ALCANZADO!" % _nivel_nuevo
	lbl_titulo.add_theme_color_override("font_color", Color(0.96, 0.80, 0.40, 1.0))
	var rango_fin: Dictionary = RangoConductor.obtener_rango(_nivel_nuevo)
	lbl_rango.text = str(rango_fin.get("nombre", "CONDUCTOR")).to_upper()
	lbl_rango.add_theme_color_override("font_color", rango_fin.get("color", Color(0.88, 0.68, 0.28, 1.0)))

	await tw_swap.finished
	if not is_instance_valid(self):
		return

	# --- FASE 3: REINICIAR BARRA AL PROGRESO ACTUAL EN EL NUEVO NIVEL ---
	sb_card.border_color = Color(0.88, 0.68, 0.28, 0.48)
	barra.value = 0.0
	var xp_pct: float = clampf(_exp_actual / _req_siguiente, 0.0, 1.0) * 100.0
	lbl_xp.text = "%d / %d XP" % [int(_exp_actual), int(_req_siguiente)]
	var tw_xp := create_tween()
	tw_xp.tween_property(barra, "value", xp_pct, 0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# --- REVELAR PREMIOS ESCALONADOS Y BOTÓN ---
	if not chips_creados.is_empty():
		hbox_premios.visible = true
		_reproducir_sonido(SFX_MONEY, -6.0)
		for i in range(chips_creados.size()):
			var chip: Control = chips_creados[i]
			create_tween().tween_property(chip, "modulate:a", 1.0, 0.28).set_delay(0.10 * float(i)).set_trans(Tween.TRANS_CUBIC)

	btn_cont.visible = true
	create_tween().tween_property(btn_cont, "modulate:a", 1.0, 0.28).set_delay(0.15).set_trans(Tween.TRANS_CUBIC)


func _crear_chip_premio(ico: Texture2D, texto: String, color_txt: Color, color_borde: Color, color_bg: Color) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(260, 74)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color_bg
	sb.set_border_width_all(2)
	sb.border_color = color_borde
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 20.0
	sb.content_margin_right = 22.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	chip.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	chip.add_child(hb)

	if ico != null:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(36, 36)
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.texture = ico
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(tr)

	var lbl := Label.new()
	lbl.text = texto
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.add_theme_font_override("font", FONT_MODERNIZ)
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", color_txt)
	hb.add_child(lbl)
	return chip


func _reproducir_sonido_level_up() -> void:
	_reproducir_sonido(SFX_LEVEL_UP, -2.0)

func _reproducir_sonido(ruta: String, vol_db: float) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var sfx := AudioStreamPlayer.new()
	sfx.stream = load(ruta) as AudioStream
	sfx.volume_db = vol_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


func _cerrar(backdrop: Control) -> void:
	if _cerrando:
		return
	_cerrando = true
	var tw := create_tween()
	tw.tween_property(backdrop, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.finished.connect(queue_free)


func _formatear_miles(valor: int) -> String:
	var texto: String = str(abs(valor))
	var longitud: int = texto.length()
	var resultado: String = ""
	for i in range(longitud):
		if i > 0 and (longitud - i) % 3 == 0:
			resultado += "."
		resultado += texto[i]
	return ("-" if valor < 0 else "") + resultado
