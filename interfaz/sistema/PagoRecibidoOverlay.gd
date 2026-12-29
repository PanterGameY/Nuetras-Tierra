class_name PagoRecibidoOverlay
extends CanvasLayer

# ═══════════════════════════════════════════════════════════════════════════
# PagoRecibidoOverlay.gd — Sistema Universal de Pagos (Automotive Glassmorphism)
# Interfaz única, llamativa y animada para acreditar y mostrar cualquier pago
# al jugador: Contenedores, Fletes Pesados, Mensajería, Misiones y Bonos.
# ═══════════════════════════════════════════════════════════════════════════

signal pago_cerrado

const FONT_MODERNIZ := preload("res://recursos/fonts/Moderniz.otf")
const FONT_CREATO_MED := preload("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf")
const ICO_DINERO := preload("res://recursos/iconos_tienda/icono_billetes.png")
const ICO_ESMERALDA := preload("res://recursos/iconos_tienda/esm_50.png")
const SFX_MONEY := "res://recursos/efectos/money.mp3"
const SFX_PREMIO := "res://recursos/efectos/pase_premio.wav"
const SFX_CLICK := "res://recursos/efectos/ui_click_grave.wav"

# Tokens Automotive Glassmorphism (diseño.md)
const C_BG_GLASS := Color(0.06, 0.07, 0.08, 0.96)
const C_SURFACE_CARD := Color(0.09, 0.10, 0.12, 0.92)
const C_SURFACE_ELEV := Color(0.12, 0.14, 0.17, 0.94)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.95)
const C_GREEN := Color(0.24, 0.86, 0.46, 0.96)
const C_TEXT_PRIMARY := Color(0.92, 0.94, 0.96, 0.98)
const C_TEXT_MUTED := Color(0.56, 0.60, 0.66, 0.90)

var _datos_pago: Dictionary = {}
var _saldo_final: float = 0.0
var _nivel_actual: int = 1
var _xp_actual: float = 0.0
var _xp_req: float = 600.0
var _cerrando: bool = false


## Punto de entrada universal: acredita el pago (si `acreditar` es true),
## registra el movimiento en el banco/Nequi, guarda progreso local y muestra la UI animada.
static func procesar_y_mostrar(tree: SceneTree, payload: Dictionary) -> CanvasLayer:
	if tree == null or tree.root == null:
		return null

	var dinero: float = maxf(0.0, float(payload.get("dinero", 0.0)))
	var exp_v: int = maxi(0, int(payload.get("experiencia", 0)))
	var esm_v: int = maxi(0, int(payload.get("esmeraldas", 0)))
	var acreditar: bool = payload.get("acreditar", true) == true
	var concepto_banco: String = str(payload.get("concepto_banco", payload.get("titulo", "Pago de trabajo")))

	var saldo_nuevo: float = 0.0
	var nivel_u: int = 1
	var xp_u: float = 0.0
	var req_u: float = 600.0

	var datos := tree.root.get_node_or_null("DatosUsuario")
	if datos:
		if acreditar:
			if dinero > 0.0 and "dinero" in datos:
				datos.dinero += dinero
			if esm_v > 0 and "esmeraldas" in datos:
				datos.esmeraldas += esm_v
			if exp_v > 0 and datos.has_method("agregar_experiencia"):
				datos.call("agregar_experiencia", exp_v)
			if datos.has_method("save_local"):
				datos.call("save_local")
		if "dinero" in datos:
			saldo_nuevo = float(datos.dinero)
		if "nivel" in datos:
			nivel_u = int(datos.nivel)
		if "experiencia" in datos:
			xp_u = float(datos.experiencia)
		req_u = float((nivel_u + 1) * 300)

	# Registrar movimiento en Nequi / Banco del CelularUI si existe
	if acreditar and dinero > 0.0:
		var cel: Node = tree.get_first_node_in_group("celular")
		if not cel:
			cel = tree.get_first_node_in_group("celular_ui")
		if not cel:
			cel = tree.root.get_node_or_null("CelularUI")
		if cel:
			if cel.has_method("registrar_movimiento_nequi"):
				cel.call("registrar_movimiento_nequi", "in", concepto_banco, dinero)
			if cel.has_method("_update_bank_display"):
				cel.call("_update_bank_display")

	var parent: Node = tree.root
	var existente := parent.get_node_or_null("PagoRecibidoOverlay")
	if is_instance_valid(existente):
		existente.queue_free()

	var overlay := new()
	overlay.name = "PagoRecibidoOverlay"
	overlay._datos_pago = payload.duplicate(true)
	overlay._saldo_final = saldo_nuevo
	overlay._nivel_actual = nivel_u
	overlay._xp_actual = xp_u
	overlay._xp_req = maxf(1.0, req_u)
	parent.add_child(overlay)
	return overlay


static func formatear_cop(monto: float) -> String:
	var entero: int = int(round(absf(monto)))
	var s := str(entero)
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c == 3 and i > 0:
			out = "." + out
			c = 0
	return "$ " + out


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_construir_y_animar()


func _reproducir_sfx(ruta: String, vol_db: float = -3.0, pitch: float = 1.0) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var asp := AudioStreamPlayer.new()
	asp.stream = load(ruta) as AudioStream
	asp.volume_db = vol_db
	asp.pitch_scale = pitch
	asp.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(asp)
	asp.play()
	asp.finished.connect(asp.queue_free)


func _construir_y_animar() -> void:
	var categoria: String = str(_datos_pago.get("categoria", "PAGO RECIBIDO")).to_upper()
	var titulo: String = str(_datos_pago.get("titulo", "SERVICIO COMPLETADO")).to_upper()
	var subtitulo: String = str(_datos_pago.get("subtitulo", ""))
	var dinero: float = maxf(0.0, float(_datos_pago.get("dinero", 0.0)))
	var exp_v: int = maxi(0, int(_datos_pago.get("experiencia", 0)))
	var esm_v: int = maxi(0, int(_datos_pago.get("esmeraldas", 0)))
	var desglose: Array = _datos_pago.get("desglose", [])

	# Fondo oscuro con desenfoque perceptual
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.02, 0.03, 0.04, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.modulate.a = 0.0
	add_child(backdrop)

	# Capa de destellos dorados ligeros (2D puros, 0 shaders pesados)
	var capa_sparks := Control.new()
	capa_sparks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(capa_sparks)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	# Tarjeta principal Automotive Glassmorphism
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1120, 0)
	var sb_card := StyleBoxFlat.new()
	sb_card.bg_color = C_BG_GLASS
	sb_card.set_border_width_all(1)
	sb_card.border_width_top = 3
	sb_card.border_color = Color(0.88, 0.68, 0.28, 0.62)
	sb_card.set_corner_radius_all(20)
	sb_card.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	sb_card.shadow_size = 36
	sb_card.shadow_offset = Vector2(0, 14)
	sb_card.content_margin_left = 54.0
	sb_card.content_margin_right = 54.0
	sb_card.content_margin_top = 36.0
	sb_card.content_margin_bottom = 38.0
	card.add_theme_stylebox_override("panel", sb_card)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vbox)

	# ── 1. PILL DE CATEGORÍA ────────────────────────────────────────────────
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb_pill := StyleBoxFlat.new()
	sb_pill.bg_color = Color(0.88, 0.68, 0.28, 0.16)
	sb_pill.set_border_width_all(1)
	sb_pill.border_color = Color(0.88, 0.68, 0.28, 0.48)
	sb_pill.set_corner_radius_all(20)
	sb_pill.content_margin_left = 22.0; sb_pill.content_margin_right = 22.0
	sb_pill.content_margin_top = 7.0; sb_pill.content_margin_bottom = 7.0
	pill.add_theme_stylebox_override("panel", sb_pill)
	vbox.add_child(pill)

	var lbl_pill := Label.new()
	lbl_pill.text = categoria
	lbl_pill.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_pill.add_theme_font_size_override("font_size", 16)
	lbl_pill.add_theme_color_override("font_color", C_AMBER)
	pill.add_child(lbl_pill)

	# ── 2. TÍTULO Y SUBTÍTULO ───────────────────────────────────────────────
	var vb_hdr := VBoxContainer.new()
	vb_hdr.add_theme_constant_override("separation", 6)
	vbox.add_child(vb_hdr)

	var lbl_tit := Label.new()
	lbl_tit.text = titulo
	lbl_tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_tit.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_tit.add_theme_font_size_override("font_size", 36)
	lbl_tit.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	vb_hdr.add_child(lbl_tit)

	if not subtitulo.is_empty():
		var lbl_sub := Label.new()
		lbl_sub.text = subtitulo
		lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_sub.add_theme_font_override("font", FONT_CREATO_MED)
		lbl_sub.add_theme_font_size_override("font_size", 22)
		lbl_sub.add_theme_color_override("font_color", C_TEXT_MUTED)
		vb_hdr.add_child(lbl_sub)

	# ── 3. BLOQUE PRINCIPAL DE PAGO ANIMADO ─────────────────────────────────
	var hero := PanelContainer.new()
	var sb_hero := StyleBoxFlat.new()
	sb_hero.bg_color = Color(0.08, 0.11, 0.10, 0.92)
	sb_hero.set_border_width_all(1)
	sb_hero.border_color = Color(0.24, 0.86, 0.46, 0.42)
	sb_hero.set_corner_radius_all(16)
	sb_hero.shadow_color = Color(0.16, 0.72, 0.36, 0.18)
	sb_hero.shadow_size = 18
	sb_hero.content_margin_left = 30.0; sb_hero.content_margin_right = 30.0
	sb_hero.content_margin_top = 22.0; sb_hero.content_margin_bottom = 22.0
	hero.add_theme_stylebox_override("panel", sb_hero)
	vbox.add_child(hero)

	var hb_hero := HBoxContainer.new()
	hb_hero.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_hero.add_theme_constant_override("separation", 22)
	hero.add_child(hb_hero)

	var emb := PanelContainer.new()
	emb.custom_minimum_size = Vector2(92, 92)
	var sb_emb := StyleBoxFlat.new()
	sb_emb.bg_color = Color(0.12, 0.18, 0.14, 0.95)
	sb_emb.set_border_width_all(2)
	sb_emb.border_color = C_GREEN
	sb_emb.set_corner_radius_all(46)
	sb_emb.set_content_margin_all(16.0)
	emb.add_theme_stylebox_override("panel", sb_emb)
	hb_hero.add_child(emb)

	var ico_din := TextureRect.new()
	ico_din.texture = ICO_DINERO
	ico_din.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_din.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emb.add_child(ico_din)

	var lbl_monto := Label.new()
	lbl_monto.text = "+ $ 0"
	lbl_monto.add_theme_font_override("font", FONT_MODERNIZ)
	lbl_monto.add_theme_font_size_override("font_size", 58)
	lbl_monto.add_theme_color_override("font_color", C_GREEN)
	hb_hero.add_child(lbl_monto)

	# ── 4. DESGLOSE DE FACTURA (SI EXISTE) ──────────────────────────────────
	if not desglose.is_empty():
		var card_det := PanelContainer.new()
		var sb_det := StyleBoxFlat.new()
		sb_det.bg_color = C_SURFACE_CARD
		sb_det.set_border_width_all(1)
		sb_det.border_color = C_BORDER_FROST
		sb_det.set_corner_radius_all(12)
		sb_det.content_margin_left = 26.0; sb_det.content_margin_right = 26.0
		sb_det.content_margin_top = 16.0; sb_det.content_margin_bottom = 16.0
		card_det.add_theme_stylebox_override("panel", sb_det)
		vbox.add_child(card_det)

		var vb_det := VBoxContainer.new()
		vb_det.add_theme_constant_override("separation", 10)
		card_det.add_child(vb_det)

		for item in desglose:
			if not (item is Dictionary):
				continue
			var val_item: float = float(item.get("valor", 0.0))
			if is_equal_approx(val_item, 0.0):
				continue
			var hb_r := HBoxContainer.new()
			vb_det.add_child(hb_r)

			var l_et := Label.new()
			l_et.text = str(item.get("etiqueta", "Concepto"))
			l_et.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l_et.add_theme_font_override("font", FONT_CREATO_MED)
			l_et.add_theme_font_size_override("font_size", 21)
			l_et.add_theme_color_override("font_color", C_TEXT_PRIMARY)
			hb_r.add_child(l_et)

			var es_bono: bool = item.get("bono", false) == true
			var l_val := Label.new()
			l_val.text = ("+ " if val_item > 0.0 else "- ") + formatear_cop(val_item)
			l_val.add_theme_font_override("font", FONT_MODERNIZ)
			l_val.add_theme_font_size_override("font_size", 21)
			l_val.add_theme_color_override("font_color", C_AMBER if es_bono else C_TEXT_PRIMARY)
			hb_r.add_child(l_val)

	# ── 5. CHIPS DE XP, ESMERALDAS Y SALDO ACTUAL ───────────────────────────
	var hb_chips := HBoxContainer.new()
	hb_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_chips.add_theme_constant_override("separation", 16)
	vbox.add_child(hb_chips)

	if exp_v > 0:
		hb_chips.add_child(_crear_chip_stat("EXPERIENCIA", "+ %d EXP" % exp_v, C_AMBER))
	if esm_v > 0:
		hb_chips.add_child(_crear_chip_stat("ESMERALDAS", "+ %d" % esm_v, Color(0.28, 0.88, 0.72, 0.96), ICO_ESMERALDA))
	hb_chips.add_child(_crear_chip_stat("SALDO EN BANCO", formatear_cop(_saldo_final), C_TEXT_PRIMARY))

	# Barra compacta de progreso de nivel
	if exp_v > 0:
		var hb_xp := HBoxContainer.new()
		hb_xp.add_theme_constant_override("separation", 14)
		vbox.add_child(hb_xp)

		var l_niv := Label.new()
		l_niv.text = "NIVEL %d" % _nivel_actual
		l_niv.add_theme_font_override("font", FONT_MODERNIZ)
		l_niv.add_theme_font_size_override("font_size", 16)
		l_niv.add_theme_color_override("font_color", C_AMBER)
		hb_xp.add_child(l_niv)

		var bar_xp := ProgressBar.new()
		bar_xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_xp.custom_minimum_size = Vector2(0, 14)
		bar_xp.show_percentage = false
		bar_xp.max_value = _xp_req
		bar_xp.value = maxf(0.0, _xp_actual - float(exp_v))
		var sb_bg := StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.14, 0.15, 0.17, 0.88)
		sb_bg.set_corner_radius_all(6)
		var sb_fill := StyleBoxFlat.new()
		sb_fill.bg_color = C_AMBER
		sb_fill.set_corner_radius_all(6)
		bar_xp.add_theme_stylebox_override("background", sb_bg)
		bar_xp.add_theme_stylebox_override("fill", sb_fill)
		hb_xp.add_child(bar_xp)

		var l_xp_num := Label.new()
		l_xp_num.text = "%d / %d XP" % [int(_xp_actual), int(_xp_req)]
		l_xp_num.add_theme_font_override("font", FONT_CREATO_MED)
		l_xp_num.add_theme_font_size_override("font_size", 16)
		l_xp_num.add_theme_color_override("font_color", C_TEXT_MUTED)
		hb_xp.add_child(l_xp_num)

		var tw_bar := create_tween()
		tw_bar.tween_interval(0.35)
		tw_bar.tween_property(bar_xp, "value", clampf(_xp_actual, 0.0, _xp_req), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# ── 6. BOTÓN COBRAR Y CONTINUAR ─────────────────────────────────────────
	var btn_ok := Button.new()
	btn_ok.text = "COBRAR Y CONTINUAR"
	btn_ok.custom_minimum_size = Vector2(420, 76)
	btn_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_ok.add_theme_font_override("font", FONT_MODERNIZ)
	btn_ok.add_theme_font_size_override("font_size", 24)
	btn_ok.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	btn_ok.focus_mode = Control.FOCUS_NONE

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.16, 0.13, 0.07, 0.94)
	sb_n.set_border_width_all(1)
	sb_n.border_width_bottom = 2
	sb_n.border_color = C_AMBER
	sb_n.set_corner_radius_all(12)
	sb_n.shadow_color = Color(0.88, 0.68, 0.28, 0.24)
	sb_n.shadow_size = 10
	btn_ok.add_theme_stylebox_override("normal", sb_n)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.24, 0.19, 0.09, 0.98)
	btn_ok.add_theme_stylebox_override("hover", sb_h)
	btn_ok.add_theme_stylebox_override("pressed", sb_h)

	btn_ok.pressed.connect(func(): _cerrar(backdrop, card))
	vbox.add_child(btn_ok)

	# ── ANIMACIONES DE ENTRADA, CONTADOR Y DESTELLOS ────────────────────────
	card.scale = Vector2(0.88, 0.88)
	card.modulate.a = 0.0
	await get_tree().process_frame
	if is_instance_valid(card):
		card.pivot_offset = card.size * 0.5

	_reproducir_sfx(SFX_PREMIO, -3.5, 1.0)
	_reproducir_sfx(SFX_MONEY, -2.0, 1.04)
	_lanzar_destellos(capa_sparks)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(backdrop, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Contador animado de dinero ($0 -> monto final)
	var tw_num := create_tween()
	tw_num.tween_method(func(v: float):
		if is_instance_valid(lbl_monto):
			lbl_monto.text = "+ " + formatear_cop(v)
	, 0.0, dinero, 1.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	# Pulso sutil del emblema de dinero
	emb.pivot_offset = Vector2(46, 46)
	var tw_p := create_tween()
	tw_p.tween_property(emb, "scale", Vector2(1.14, 1.14), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_p.tween_property(emb, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_SINE)


func _crear_chip_stat(etiqueta: String, valor: String, col_val: Color, icono: Texture2D = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_SURFACE_ELEV
	sb.set_border_width_all(1)
	sb.border_color = C_BORDER_FROST
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18.0; sb.content_margin_right = 18.0
	sb.content_margin_top = 12.0; sb.content_margin_bottom = 12.0
	p.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(vb)

	var l_et := Label.new()
	l_et.text = etiqueta
	l_et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_et.add_theme_font_override("font", FONT_CREATO_MED)
	l_et.add_theme_font_size_override("font_size", 14)
	l_et.add_theme_color_override("font_color", C_TEXT_MUTED)
	vb.add_child(l_et)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)

	if icono:
		var tr := TextureRect.new()
		tr.texture = icono
		tr.custom_minimum_size = Vector2(26, 26)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(tr)

	var l_val := Label.new()
	l_val.text = valor
	l_val.add_theme_font_override("font", FONT_MODERNIZ)
	l_val.add_theme_font_size_override("font_size", 22)
	l_val.add_theme_color_override("font_color", col_val)
	hb.add_child(l_val)
	return p


func _lanzar_destellos(capa: Control) -> void:
	var vp_sz := get_viewport().get_visible_rect().size
	var centro := vp_sz * 0.5
	for i in range(18):
		var dot := Panel.new()
		var sz := randf_range(6.0, 13.0)
		dot.size = Vector2(sz, sz)
		dot.position = centro + Vector2(randf_range(-180.0, 180.0), randf_range(-90.0, 90.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = C_AMBER if (i % 2 == 0) else C_GREEN
		sb.set_corner_radius_all(int(sz * 0.5))
		dot.add_theme_stylebox_override("panel", sb)
		capa.add_child(dot)

		var ang := randf_range(0.0, TAU)
		var dist := randf_range(260.0, 560.0)
		var destino := dot.position + Vector2(cos(ang), sin(ang)) * dist
		var dur := randf_range(0.75, 1.35)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(dot, "position", destino, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(dot.queue_free)


func _cerrar(backdrop: Control, card: Control) -> void:
	if _cerrando:
		return
	_cerrando = true
	_reproducir_sfx(SFX_CLICK, -4.0, 1.0)
	var tw := create_tween().set_parallel(true)
	if is_instance_valid(card):
		tw.tween_property(card, "scale", Vector2(0.92, 0.92), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(card, "modulate:a", 0.0, 0.20)
	if is_instance_valid(backdrop):
		tw.tween_property(backdrop, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(func():
		pago_cerrado.emit()
		queue_free()
	)
