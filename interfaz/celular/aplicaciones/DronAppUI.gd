extends Control
class_name DronAppUI

# ══════════════════════════════════════════════════════════════════════════════
# DronAppUI.gd — Centro de Vuelo del Dron Aéreo (Botones Cuadrados Grandes)
# Estética: Glassmorphism Automotriz (Nuestra Tierra 2.0)
# ══════════════════════════════════════════════════════════════════════════════

signal volver_pressed()
signal despegar_solicitado(config: Dictionary)

const C_BG_DARK    := Color(0.055, 0.065, 0.080, 0.98)
const C_CARD       := Color(0.085, 0.095, 0.118, 0.94)
const C_ELEVATED   := Color(0.120, 0.138, 0.170, 0.96)
const C_BORDER     := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER      := Color(0.88, 0.68, 0.28, 0.96)
const C_CRIMSON    := Color(0.78, 0.28, 0.26, 0.96)
const C_TEXT       := Color(0.93, 0.95, 0.97, 0.98)
const C_TEXT_MUTED := Color(0.58, 0.62, 0.68, 0.90)

const ICO_DRON       := "res://recursos/iconos app/app_dron.svg"
const ICO_DESPEGAR   := "res://recursos/iconos app/dron/ico_despegar.svg"
const ICO_MODO       := "res://recursos/iconos app/dron/ico_modo.svg"
const ICO_LENTE      := "res://recursos/iconos app/dron/ico_lente.svg"
const ICO_SALIR      := "res://recursos/iconos app/dron/ico_salir.svg"
const ICO_CAMARA     := "res://recursos/iconos app/dron/ico_camara.svg"
const ICO_TARGET     := "res://recursos/iconos app/dron/ico_target.svg"

const NOMBRES_MODO   := ["LIBRE", "ORBITA", "SEGUIR", "DRONIE"]
const ICONOS_MODO    := [ICO_MODO, ICO_TARGET, ICO_CAMARA, ICO_DESPEGAR]
const NOMBRES_LENTE  := ["24mm", "35mm", "50mm", "85mm"]
const NOMBRES_FILTRO := ["NATURAL", "AMBAR", "NOCHE", "B&N", "VINTAGE"]
const NOMBRES_VEL    := ["CINE", "NORMAL", "SPORT"]

var _font: FontFile = null

var _cfg_modo: int = 0
var _cfg_lente: int = 1
var _cfg_filtro: int = 0
var _cfg_vel: int = 0
var _cfg_1080p: bool = false

var _ajustes_overlay: Panel = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load("res://recursos/fonts/Moderniz.otf") as FontFile
	_construir_ui()

func _construir_ui() -> void:
	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", _st_panel(C_BG_DARK, 16, C_BORDER, 0))
	add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, 20)
	bg.add_child(m)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	m.add_child(root)

	# ── Header Limpio ──
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)

	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(58, 58)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.texture = load(ICO_DRON) as Texture2D
	header.add_child(ico)

	var title := Label.new()
	title.text = "DRON"
	if _font: title.add_theme_font_override("font", _font)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", C_TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	# ── Centro Principal con Botones Cuadrados Grandes ──
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_child(center)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	center.add_child(row)

	# 1. Botón Cuadrado Gigante: DESPEGAR
	var btn_launch := _crear_boton_cuadrado("DESPEGAR", ICO_DESPEGAR, Vector2(310, 320), 120, 32, C_AMBER, true, func(): _solicitar_despegue())
	row.add_child(btn_launch)

	# 2. Bloque Cuadrado 2x2 de MODOS Grandes
	var modo_card := PanelContainer.new()
	modo_card.add_theme_stylebox_override("panel", _st_panel(C_CARD, 22, C_BORDER, 16))
	row.add_child(modo_card)

	var modo_grid := GridContainer.new()
	modo_grid.columns = 2
	modo_grid.add_theme_constant_override("h_separation", 14)
	modo_grid.add_theme_constant_override("v_separation", 14)
	modo_card.add_child(modo_grid)

	var modo_btns: Array[Button] = []
	for i in range(NOMBRES_MODO.size()):
		var b := _crear_boton_cuadrado(NOMBRES_MODO[i], ICONOS_MODO[i], Vector2(182, 138), 64, 21, C_AMBER, i == _cfg_modo, Callable())
		var idx := i
		b.pressed.connect(func() -> void:
			_cfg_modo = idx
			for j in range(modo_btns.size()):
				_aplicar_estilo_cuadrado(modo_btns[j], j == idx, C_AMBER)
		)
		modo_btns.append(b)
		modo_grid.add_child(b)

	# 3. Botón Cuadrado Grande: AJUSTES
	var btn_adj := _crear_boton_cuadrado("AJUSTES", ICO_LENTE, Vector2(250, 320), 106, 28, C_AMBER, false, func(): _ajustes_overlay.visible = true)
	row.add_child(btn_adj)

	_construir_ajustes_overlay(body)

func _construir_ajustes_overlay(parent: Control) -> void:
	_ajustes_overlay = Panel.new()
	_ajustes_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ajustes_overlay.add_theme_stylebox_override("panel", _st_panel(C_BG_DARK, 16, C_BORDER, 0))
	_ajustes_overlay.visible = false
	parent.add_child(_ajustes_overlay)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	_ajustes_overlay.add_child(root)

	# Header estilo Ajustes Generales
	var hdr_pad := MarginContainer.new()
	hdr_pad.add_theme_constant_override("margin_left", 24)
	hdr_pad.add_theme_constant_override("margin_right", 24)
	hdr_pad.add_theme_constant_override("margin_top", 12)
	hdr_pad.add_theme_constant_override("margin_bottom", 12)
	root.add_child(hdr_pad)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	hdr_pad.add_child(top)

	var lbl := Label.new()
	lbl.text = "AJUSTES DEL DRON"
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font: lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", C_AMBER)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(lbl)

	# Scroll estilo Ajustes Generales con scrollbar ámbar ancho (36px)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v_bar := scroll.get_v_scroll_bar()
	if v_bar:
		v_bar.custom_minimum_size = Vector2(36, 0)
		var sb_track := StyleBoxFlat.new()
		sb_track.bg_color = Color(0.06, 0.07, 0.08, 0.75)
		sb_track.set_corner_radius_all(14)
		var sb_grab := StyleBoxFlat.new()
		sb_grab.bg_color = Color(0.88, 0.68, 0.28, 0.85)
		sb_grab.set_corner_radius_all(14)
		var sb_grab_hi := sb_grab.duplicate() as StyleBoxFlat
		sb_grab_hi.bg_color = Color(0.95, 0.76, 0.35, 1.0)
		v_bar.add_theme_stylebox_override("scroll", sb_track)
		v_bar.add_theme_stylebox_override("grabber", sb_grab)
		v_bar.add_theme_stylebox_override("grabber_highlight", sb_grab_hi)
		v_bar.add_theme_stylebox_override("grabber_pressed", sb_grab_hi)
	root.add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(margin)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 18)
	margin.add_child(list)

	list.add_child(_crear_tarjeta_chips_ajustes("LENTE / OPTICA", NOMBRES_LENTE, _cfg_lente, func(i: int): _cfg_lente = i))
	list.add_child(_crear_tarjeta_filtro_con_preview())
	list.add_child(_crear_tarjeta_chips_ajustes("VELOCIDAD Y GIMBAL", NOMBRES_VEL, _cfg_vel, func(i: int): _cfg_vel = i))
	list.add_child(_crear_tarjeta_chips_ajustes("CALIDAD DE VIDEO", ["720P HD", "1080P FULL HD"], 1 if _cfg_1080p else 0, func(i: int): _cfg_1080p = (i == 1)))

	# Footer fijo visible con botón LISTO en ámbar sólido
	var footer_pad := MarginContainer.new()
	footer_pad.add_theme_constant_override("margin_left", 70)
	footer_pad.add_theme_constant_override("margin_right", 70)
	footer_pad.add_theme_constant_override("margin_top", 10)
	footer_pad.add_theme_constant_override("margin_bottom", 14)
	root.add_child(footer_pad)

	var b_footer_ok := Button.new()
	b_footer_ok.text = "GUARDAR Y VOLVER"
	b_footer_ok.custom_minimum_size = Vector2(0, 66)
	b_footer_ok.focus_mode = Control.FOCUS_NONE
	b_footer_ok.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _font: b_footer_ok.add_theme_font_override("font", _font)
	b_footer_ok.add_theme_font_size_override("font_size", 24)
	b_footer_ok.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
	var st_f := StyleBoxFlat.new()
	st_f.bg_color = C_AMBER
	st_f.set_corner_radius_all(12)
	b_footer_ok.add_theme_stylebox_override("normal", st_f)
	var st_fh := st_f.duplicate() as StyleBoxFlat
	st_fh.bg_color = st_f.bg_color.lightened(0.12)
	b_footer_ok.add_theme_stylebox_override("hover", st_fh)
	b_footer_ok.add_theme_stylebox_override("pressed", st_fh)
	b_footer_ok.pressed.connect(func(): _ajustes_overlay.visible = false)
	footer_pad.add_child(b_footer_ok)

func _crear_tarjeta_filtro_con_preview() -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.10, 0.12, 0.90)
	st.set_corner_radius_all(12)
	st.set_border_width_all(1)
	st.border_color = Color(0.78, 0.81, 0.85, 0.22)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	st.shadow_size = 5
	card.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	card.add_child(hbox)

	var accent_bar := ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(4, 42)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.color = Color(0.88, 0.68, 0.28, 0.92)
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(accent_bar)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	hbox.add_child(body)

	var lbl := Label.new()
	lbl.text = "FILTRO DE COLOR"
	if _font: lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", C_TEXT)
	body.add_child(lbl)

	# Contenedor de Preview en vivo
	var prev_wrap := PanelContainer.new()
	prev_wrap.custom_minimum_size = Vector2(0, 150)
	prev_wrap.add_theme_stylebox_override("panel", _st_panel(Color(0.04, 0.05, 0.07, 1.0), 10, C_BORDER, 2))
	body.add_child(prev_wrap)

	var prev_tex := TextureRect.new()
	prev_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prev_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prev_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	prev_tex.texture = _obtener_textura_preview_filtro()

	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform int filter_mode = 0;
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	vec3 rgb = col.rgb;
	if (filter_mode == 1) {
		rgb.r = min(1.0, rgb.r * 1.12 + 0.03);
		rgb.g = min(1.0, rgb.g * 1.02 + 0.01);
		rgb.b = rgb.b * 0.84;
		rgb = mix(vec3(0.5), rgb, 1.10);
	} else if (filter_mode == 2) {
		rgb = mix(vec3(0.5), rgb, 1.18);
		rgb.r *= 0.88;
		rgb.g *= 1.02;
		rgb.b = min(1.0, rgb.b * 1.18 + 0.02);
	} else if (filter_mode == 3) {
		float l = dot(rgb, vec3(0.299, 0.587, 0.114));
		l = smoothstep(0.05, 0.95, l);
		rgb = vec3(l);
	} else if (filter_mode == 4) {
		float l = dot(rgb, vec3(0.3, 0.59, 0.11));
		rgb = mix(vec3(l), rgb, 0.65);
		rgb.r = min(1.0, rgb.r * 1.10 + 0.04);
		rgb.g = min(1.0, rgb.g * 1.02 + 0.02);
		rgb.b *= 0.82;
	}
	COLOR = vec4(clamp(rgb, 0.0, 1.0), col.a);
}
"""
	var sh_mat := ShaderMaterial.new()
	sh_mat.shader = sh
	sh_mat.set_shader_parameter("filter_mode", _cfg_filtro)
	prev_tex.material = sh_mat
	prev_wrap.add_child(prev_tex)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.anchor_left = 0.02; badge.anchor_top = 0.08
	badge.add_theme_stylebox_override("panel", _st_panel(Color(0.05, 0.06, 0.08, 0.86), 8, C_AMBER, 6))
	var badge_lbl := Label.new()
	badge_lbl.text = "VISTA PREVIA: " + NOMBRES_FILTRO[_cfg_filtro]
	if _font: badge_lbl.add_theme_font_override("font", _font)
	badge_lbl.add_theme_font_size_override("font_size", 15)
	badge_lbl.add_theme_color_override("font_color", C_AMBER)
	badge.add_child(badge_lbl)
	prev_wrap.add_child(badge)

	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 8)
	body.add_child(chip_row)

	var botones: Array[Button] = []
	var aplicar_estilos := func(sel: int):
		for i in range(botones.size()):
			var b := botones[i]
			var bst := StyleBoxFlat.new()
			bst.set_corner_radius_all(10)
			if i == sel:
				bst.bg_color = Color(0.88, 0.68, 0.28, 0.92)
				b.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
			else:
				bst.bg_color = Color(0.09, 0.10, 0.12, 0.90)
				bst.set_border_width_all(1)
				bst.border_color = Color(0.78, 0.81, 0.85, 0.22)
				b.add_theme_color_override("font_color", C_TEXT)
			b.add_theme_stylebox_override("normal", bst)
			b.add_theme_stylebox_override("hover", bst)
			b.add_theme_stylebox_override("pressed", bst)

	for i in range(NOMBRES_FILTRO.size()):
		var b := Button.new()
		b.text = NOMBRES_FILTRO[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 72)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if _font: b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", 22)
		var idx := i
		b.pressed.connect(func():
			_cfg_filtro = idx
			aplicar_estilos.call(idx)
			sh_mat.set_shader_parameter("filter_mode", idx)
			badge_lbl.text = "VISTA PREVIA: " + NOMBRES_FILTRO[idx]
		)
		botones.append(b)
		chip_row.add_child(b)

	aplicar_estilos.call(clampi(_cfg_filtro, 0, NOMBRES_FILTRO.size() - 1))
	return card

func _obtener_textura_preview_filtro() -> Texture2D:
	# Usar la última foto capturada por el dron si existe; si no, generar escena paisajística de muestra
	var fotos := DronGrabadorVideo.listar_fotos()
	if not fotos.is_empty():
		var p_path := ProjectSettings.globalize_path(str(fotos[0].get("path", "")))
		if FileAccess.file_exists(p_path):
			var img_f := Image.load_from_file(p_path)
			if img_f and not img_f.is_empty():
				return ImageTexture.create_from_image(img_f)

	var w := 320
	var h := 120
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var t := float(y) / float(h)
		for x in range(w):
			var col: Color
			if t < 0.55:
				# Cielo con degradado cálido hacia el horizonte
				var k := t / 0.55
				col = Color(0.16, 0.42, 0.78).lerp(Color(0.92, 0.68, 0.42), k * k)
			elif t < 0.68:
				# Montañas al fondo
				var ridge := 0.55 + sin(float(x) * 0.035) * 0.04 + cos(float(x) * 0.08) * 0.02
				col = Color(0.16, 0.24, 0.30) if t > ridge else Color(0.88, 0.66, 0.42)
			else:
				# Carretera y pasto
				var road_half := (t - 0.65) * 0.55
				var dx := absf((float(x) / float(w)) - 0.5)
				if dx < road_half:
					col = Color(0.95, 0.82, 0.25) if dx < 0.012 else Color(0.16, 0.18, 0.20)
				else:
					col = Color(0.24, 0.42, 0.18)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _crear_tarjeta_chips_ajustes(titulo: String, opciones: Array, activo_idx: int, on_select: Callable) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 92)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.10, 0.12, 0.90)
	st.set_corner_radius_all(12)
	st.set_border_width_all(1)
	st.border_color = Color(0.78, 0.81, 0.85, 0.22)
	st.content_margin_left = 24
	st.content_margin_right = 24
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	st.shadow_size = 5
	card.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	card.add_child(hbox)

	var accent_bar := ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(4, 42)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.color = Color(0.88, 0.68, 0.28, 0.92)
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(accent_bar)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_theme_constant_override("separation", 10)
	hbox.add_child(body)

	var lbl := Label.new()
	lbl.text = titulo
	if _font: lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", C_TEXT)
	body.add_child(lbl)

	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 8)
	body.add_child(chip_row)

	var botones: Array[Button] = []
	var aplicar_estilos := func(sel: int):
		for i in range(botones.size()):
			var b := botones[i]
			var bst := StyleBoxFlat.new()
			bst.set_corner_radius_all(10)
			if i == sel:
				bst.bg_color = Color(0.88, 0.68, 0.28, 0.92)
				b.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
			else:
				bst.bg_color = Color(0.09, 0.10, 0.12, 0.90)
				bst.set_border_width_all(1)
				bst.border_color = Color(0.78, 0.81, 0.85, 0.22)
				b.add_theme_color_override("font_color", C_TEXT)
			b.add_theme_stylebox_override("normal", bst)
			b.add_theme_stylebox_override("hover", bst)
			b.add_theme_stylebox_override("pressed", bst)

	for i in range(opciones.size()):
		var b := Button.new()
		b.text = str(opciones[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 72)
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if _font: b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", 24)
		var idx := i
		b.pressed.connect(func():
			aplicar_estilos.call(idx)
			on_select.call(idx)
		)
		botones.append(b)
		chip_row.add_child(b)

	aplicar_estilos.call(clampi(activo_idx, 0, max(0, opciones.size() - 1)))
	return card

func _solicitar_despegue() -> void:
	emit_signal("despegar_solicitado", {
		"modo": _cfg_modo,
		"lente_idx": _cfg_lente,
		"filtro_idx": _cfg_filtro,
		"perfil_vel": _cfg_vel,
		"calidad_1080p": _cfg_1080p,
	})

func _st_panel(bg: Color, rad: int, border: Color, pad: int = 12) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_border_width_all(1)
	st.border_color = border
	st.set_corner_radius_all(rad)
	st.set_content_margin_all(pad)
	return st

func _crear_boton_cuadrado(texto: String, icon_path: String, sz: Vector2, icon_sz: int, f_size: int, accent: Color, activo: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_aplicar_estilo_cuadrado(b, activo, accent)
	if cb.is_valid():
		b.pressed.connect(cb)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)

	var ico := TextureRect.new()
	ico.custom_minimum_size = Vector2(icon_sz, icon_sz)
	ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.texture = load(icon_path) as Texture2D
	vb.add_child(ico)

	var lbl := Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font: lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", f_size)
	lbl.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(lbl)

	return b

func _crear_boton_compacto(texto: String, accent: Color, cb: Callable, f_size: int = 18, min_sz: Vector2 = Vector2(120, 52), icon_path: String = "", icon_w: int = 28) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = min_sz
	if not icon_path.is_empty():
		var tex := load(icon_path) as Texture2D
		if tex:
			b.icon = tex
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", icon_w)
			b.add_theme_constant_override("h_separation", 8)
			b.add_theme_color_override("icon_normal_color", C_TEXT)
			b.add_theme_color_override("icon_hover_color", C_AMBER)
			b.add_theme_color_override("icon_pressed_color", C_AMBER)
	if _font: b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", f_size)
	b.add_theme_color_override("font_color", C_TEXT)
	_aplicar_estilo_cuadrado(b, accent == C_AMBER, accent)
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

func _aplicar_estilo_cuadrado(b: Button, activo: bool, custom_accent: Color = C_AMBER) -> void:
	var col := custom_accent if activo else C_ELEVATED
	var st := StyleBoxFlat.new()
	if activo:
		st.bg_color = Color(col.r * 0.36, col.g * 0.36, col.b * 0.36, 0.96)
		st.border_color = col
		st.set_border_width_all(2)
	elif custom_accent == C_CRIMSON:
		st.bg_color = Color(custom_accent.r * 0.28, custom_accent.g * 0.28, custom_accent.b * 0.28, 0.92)
		st.border_color = custom_accent
		st.set_border_width_all(1)
	else:
		st.bg_color = Color(0.09, 0.10, 0.13, 0.90)
		st.border_color = C_BORDER
		st.set_border_width_all(1)
	st.set_corner_radius_all(18)
	st.set_content_margin_all(8)
	b.add_theme_stylebox_override("normal", st)
	var sth := st.duplicate() as StyleBoxFlat
	sth.bg_color = st.bg_color.lightened(0.14)
	b.add_theme_stylebox_override("hover", sth)
	b.add_theme_stylebox_override("pressed", sth)
