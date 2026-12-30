extends Control
class_name ControlGruaHUD

## Interfaz vehicular independiente (Automotive Glassmorphism) para la Reach Stacker:
## - Modo Conducción: Volante interactivo + Pedales (GAS/FRENO) + selector D/R.
## - Modo Gancho: Doble joystick con JoystickShader.gdshader e iconos SVG.
## - Arrastre libre en pantalla: rota la cámara orbital 360° alrededor de la grúa.
## - Telemetría compacta + botón de cámara + botón de bajar de la grúa.
## - Sin banners de notificación arriba (usa NotificationManager / CelularUI).

signal agarrar_soltar_pressed
signal salir_grua_pressed
signal cambiar_camara_pressed
signal camara_orbitada(delta_px: Vector2)

const SHADER_JOY := "res://interfaz/hud/a_pie/JoystickShader.gdshader"
const SHADER_PEDAL := "res://shaders/ui/accelerador_freno.gdshader"
const FUENTE_MOD := "res://recursos/fonts/Moderniz.otf"
const TEX_VOLANTE := "res://interfaz/hud/conduccion/volante_hud.svg"
const DIR_ICOS := "res://recursos/iconos/grua/"
const SFX_SHIFT := "res://recursos/sonidos_vehiculo/motor/camion_pesado/default_shift.wav"

# Tokens Automotive Glassmorphism (diseño.md)
const C_BG_PANEL := Color(0.06, 0.07, 0.08, 0.86)
const C_BG_BTN := Color(0.08, 0.09, 0.11, 0.80)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.92)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_TEXT_PRIMARY := Color(0.88, 0.90, 0.93, 0.95)
const C_TEXT_MUTED := Color(0.56, 0.60, 0.65, 0.88)

# Salidas continuas que lee ReachStackerVehiculo
var direccion_volante: float = 0.0   # -1 (izq) .. +1 (der)
var pedal_gas: float = 0.0           # 0 .. 1
var pedal_freno: float = 0.0         # 0 .. 1
var marcha_reversa: bool = false
var joy_izq: Vector2 = Vector2.ZERO  # X: rotar spreader | Y: bajar/subir ajuste gancho
var joy_der: Vector2 = Vector2.ZERO  # X: recoger/estirar | Y: bajar/subir brazo
var modo_gancho: bool = false

# Referencias UI
var btn_agarrar: Button = null
var btn_salir: Button = null
var btn_camara: Button = null

var _lbl_vel: Label = null
var _lbl_brazo: Label = null
var _btn_modo_volante: Button = null
var _btn_modo_gancho: Button = null
var _grupo_conduccion: Control = null
var _grupo_gancho: Control = null
var _btn_d: Button = null
var _btn_r: Button = null

# Estado táctil / ratón (incluye dedo independiente para órbita de cámara)
var _panel_vol: Control = null
var _volante_tex: TextureRect = null
var _vol_dedo: int = -1
var _vol_ang_prev: float = 0.0
var _gas_dedo: int = -1
var _freno_dedo: int = -1
var _panel_gas: Control = null
var _panel_freno: Control = null
var _sfx_ui: AudioStreamPlayer = null

var _ji_rect: ColorRect = null
var _jd_rect: ColorRect = null
var _ji_dedo: int = -1
var _jd_dedo: int = -1

var _cam_dedo: int = -1
var _cam_pos_prev: Vector2 = Vector2.ZERO
var _zonas_ui_bloqueo: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(SFX_SHIFT):
		_sfx_ui = AudioStreamPlayer.new()
		_sfx_ui.stream = load(SFX_SHIFT) as AudioStream
		_sfx_ui.volume_db = -6.0
		add_child(_sfx_ui)
	_construir_ui()
	set_modo_gancho(false)


func set_modo_gancho(activo: bool) -> void:
	modo_gancho = activo
	if is_instance_valid(_grupo_conduccion):
		_grupo_conduccion.visible = not activo
	if is_instance_valid(_grupo_gancho):
		_grupo_gancho.visible = activo
	# Resetear entradas al cambiar de modo
	_vol_dedo = -1; _gas_dedo = -1; _freno_dedo = -1
	_ji_dedo = -1; _jd_dedo = -1
	direccion_volante = 0.0; pedal_gas = 0.0; pedal_freno = 0.0
	joy_izq = Vector2.ZERO; joy_der = Vector2.ZERO
	_actualizar_shader_joy(_ji_rect, Vector2.ZERO)
	_actualizar_shader_joy(_jd_rect, Vector2.ZERO)
	if is_instance_valid(_volante_tex):
		_volante_tex.rotation = 0.0

	if is_instance_valid(_btn_modo_volante):
		_estilar_toggle(_btn_modo_volante, not activo)
	if is_instance_valid(_btn_modo_gancho):
		_estilar_toggle(_btn_modo_gancho, activo)


func actualizar_telemetria(kmh: float, boom_ang: float, boom_ext: float, spr_yaw: float, cargado: bool) -> void:
	if is_instance_valid(_lbl_vel):
		_lbl_vel.text = "%02d KM/H" % int(round(kmh))
	if is_instance_valid(_lbl_brazo):
		var est := "CARGADO" if cargado else "VACÍO"
		_lbl_brazo.text = "BRAZO %.0f°  •  EXT %.1fm  •  GIRO %.0f°  •  %s" % [boom_ang, boom_ext, spr_yaw, est]


func _construir_ui() -> void:
	var fuente_mod: Font = load(FUENTE_MOD) if ResourceLoader.exists(FUENTE_MOD) else null
	_zonas_ui_bloqueo.clear()

	# ── 1. TELEMETRÍA COMPACTA SUPERIOR IZQUIERDA (GLASSMORPHISM) ───────────
	var panel_tel := PanelContainer.new()
	panel_tel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	panel_tel.offset_left = 28; panel_tel.offset_right = 560
	panel_tel.offset_top = 24; panel_tel.offset_bottom = 114
	_estilar_glass(panel_tel, C_BG_PANEL, C_BORDER_FROST, 12)
	add_child(panel_tel)
	_zonas_ui_bloqueo.append(panel_tel)

	var vb_t := VBoxContainer.new()
	vb_t.add_theme_constant_override("separation", 4)
	panel_tel.add_child(vb_t)

	var hb_t1 := HBoxContainer.new()
	hb_t1.add_theme_constant_override("separation", 14)
	vb_t.add_child(hb_t1)

	var lbl_tag := Label.new()
	lbl_tag.text = "REACH STACKER"
	lbl_tag.add_theme_font_size_override("font_size", 20)
	lbl_tag.add_theme_color_override("font_color", C_AMBER)
	if fuente_mod: lbl_tag.add_theme_font_override("font", fuente_mod)
	hb_t1.add_child(lbl_tag)

	_lbl_vel = Label.new()
	_lbl_vel.text = "00 KM/H"
	_lbl_vel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_vel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_vel.add_theme_font_size_override("font_size", 24)
	_lbl_vel.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	if fuente_mod: _lbl_vel.add_theme_font_override("font", fuente_mod)
	hb_t1.add_child(_lbl_vel)

	_lbl_brazo = Label.new()
	_lbl_brazo.text = "BRAZO 16°  •  EXT 0.0m  •  GIRO 0°  •  VACÍO"
	_lbl_brazo.add_theme_font_size_override("font_size", 15)
	_lbl_brazo.add_theme_color_override("font_color", C_TEXT_MUTED)
	vb_t.add_child(_lbl_brazo)

	# ── 2. CONTROLES SUPERIORES (A LA IZQUIERDA DE LOS BOTONES DEL SISTEMA) ──
	# Posicionados en -620..-240 igual que BarraRapidaSuperior de UIVehiculo.tscn para no tapar el menú/celular
	var hb_top_r := HBoxContainer.new()
	hb_top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hb_top_r.offset_left = -620; hb_top_r.offset_right = -240
	hb_top_r.offset_top = 24; hb_top_r.offset_bottom = 92
	hb_top_r.add_theme_constant_override("separation", 14)
	add_child(hb_top_r)
	_zonas_ui_bloqueo.append(hb_top_r)

	btn_camara = Button.new()
	btn_camara.text = "CÁMARA"
	btn_camara.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_camara.custom_minimum_size = Vector2(150, 68)
	btn_camara.add_theme_font_size_override("font_size", 20)
	if fuente_mod: btn_camara.add_theme_font_override("font", fuente_mod)
	btn_camara.focus_mode = Control.FOCUS_NONE
	_estilar_btn(btn_camara, C_BG_BTN, C_BORDER_FROST, C_AMBER)
	btn_camara.pressed.connect(func(): cambiar_camara_pressed.emit())
	hb_top_r.add_child(btn_camara)

	btn_salir = Button.new()
	btn_salir.text = "BAJAR"
	btn_salir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_salir.custom_minimum_size = Vector2(160, 68)
	btn_salir.add_theme_font_size_override("font_size", 20)
	if fuente_mod: btn_salir.add_theme_font_override("font", fuente_mod)
	btn_salir.focus_mode = Control.FOCUS_NONE
	_estilar_btn(btn_salir, Color(0.22, 0.10, 0.10, 0.88), C_CRIMSON, C_CRIMSON)
	btn_salir.pressed.connect(func(): salir_grua_pressed.emit())
	hb_top_r.add_child(btn_salir)

	# ── 3. SELECTOR ENCIMA DEL VOLANTE (VOLANTE vs GANCHO) ──────────────────
	var cont_sw := PanelContainer.new()
	cont_sw.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	cont_sw.offset_left = 104; cont_sw.offset_right = 384
	cont_sw.offset_top = -690; cont_sw.offset_bottom = -566
	_estilar_glass(cont_sw, C_BG_PANEL, C_BORDER_FROST, 14)
	add_child(cont_sw)
	_zonas_ui_bloqueo.append(cont_sw)

	var hb_sw := HBoxContainer.new()
	hb_sw.add_theme_constant_override("separation", 14)
	cont_sw.add_child(hb_sw)

	_btn_modo_volante = _crear_btn_icono(DIR_ICOS + "ico_volante.svg", "Modo Conducción")
	_btn_modo_volante.pressed.connect(func(): set_modo_gancho(false))
	hb_sw.add_child(_btn_modo_volante)

	_btn_modo_gancho = _crear_btn_icono(DIR_ICOS + "ico_gancho.svg", "Modo Brazo / Gancho")
	_btn_modo_gancho.pressed.connect(func(): set_modo_gancho(true))
	hb_sw.add_child(_btn_modo_gancho)

	# ── 4. GRUPO MODO CONDUCCIÓN (VOLANTE + PEDALES + D/R) ──────────────────
	_grupo_conduccion = Control.new()
	_grupo_conduccion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grupo_conduccion.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grupo_conduccion)

	var panel_vol := Control.new()
	panel_vol.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel_vol.offset_left = 54; panel_vol.offset_right = 544
	panel_vol.offset_top = -542; panel_vol.offset_bottom = -52
	panel_vol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grupo_conduccion.add_child(panel_vol)
	_panel_vol = panel_vol

	_volante_tex = TextureRect.new()
	_volante_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_volante_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_volante_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_volante_tex.pivot_offset = Vector2(245, 245)
	_volante_tex.self_modulate = Color(1, 1, 1, 0.92)
	_volante_tex.mouse_filter = Control.MOUSE_FILTER_STOP
	_volante_tex.resized.connect(func():
		if is_instance_valid(_volante_tex):
			_volante_tex.pivot_offset = _volante_tex.size * 0.5
	)
	if ResourceLoader.exists(TEX_VOLANTE):
		_volante_tex.texture = load(TEX_VOLANTE) as Texture2D
	panel_vol.add_child(_volante_tex)

	var panel_dr := PanelContainer.new()
	panel_dr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	panel_dr.offset_left = -162; panel_dr.offset_right = -48
	panel_dr.offset_top = -658; panel_dr.offset_bottom = -438
	_estilar_glass(panel_dr, C_BG_PANEL, C_BORDER_FROST, 14)
	_grupo_conduccion.add_child(panel_dr)
	_zonas_ui_bloqueo.append(panel_dr)

	var vb_dr := VBoxContainer.new()
	vb_dr.add_theme_constant_override("separation", 12)
	panel_dr.add_child(vb_dr)

	_btn_d = Button.new()
	_btn_d.text = "D"
	_btn_d.custom_minimum_size = Vector2(72, 76)
	_btn_d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_btn_d.add_theme_font_size_override("font_size", 28)
	if fuente_mod: _btn_d.add_theme_font_override("font", fuente_mod)
	_btn_d.focus_mode = Control.FOCUS_NONE
	_btn_d.pressed.connect(func(): _set_reversa(false))
	vb_dr.add_child(_btn_d)

	_btn_r = Button.new()
	_btn_r.text = "R"
	_btn_r.custom_minimum_size = Vector2(72, 76)
	_btn_r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_btn_r.add_theme_font_size_override("font_size", 28)
	if fuente_mod: _btn_r.add_theme_font_override("font", fuente_mod)
	_btn_r.focus_mode = Control.FOCUS_NONE
	_btn_r.pressed.connect(func(): _set_reversa(true))
	vb_dr.add_child(_btn_r)
	_set_reversa(false)

	var cr_freno := ColorRect.new()
	cr_freno.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cr_freno.offset_left = -460; cr_freno.offset_right = -216
	cr_freno.offset_top = -218; cr_freno.offset_bottom = -28
	cr_freno.mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(SHADER_PEDAL):
		var sm_f := ShaderMaterial.new()
		sm_f.shader = load(SHADER_PEDAL) as Shader
		sm_f.set_shader_parameter("amount", 0.0)
		sm_f.set_shader_parameter("base_color", Color(0.06, 0.07, 0.09, 0.88))
		sm_f.set_shader_parameter("accent_color", Color(0.92, 0.2, 0.24, 1.0))
		sm_f.set_shader_parameter("outline_color", Color(0.24, 0.16, 0.18, 0.85))
		sm_f.set_shader_parameter("pedal_width", 0.451)
		sm_f.set_shader_parameter("pedal_height", 0.397)
		sm_f.set_shader_parameter("radius", 0.045)
		sm_f.set_shader_parameter("outline_width", 0.008)
		sm_f.set_shader_parameter("pedal_center", Vector2(0.5, 0.5))
		cr_freno.material = sm_f
	_grupo_conduccion.add_child(cr_freno)
	_panel_freno = cr_freno

	var cr_gas := ColorRect.new()
	cr_gas.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	cr_gas.offset_left = -196; cr_gas.offset_right = -28
	cr_gas.offset_top = -408; cr_gas.offset_bottom = -28
	cr_gas.mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(SHADER_PEDAL):
		var sm_g := ShaderMaterial.new()
		sm_g.shader = load(SHADER_PEDAL) as Shader
		sm_g.set_shader_parameter("amount", 0.0)
		sm_g.set_shader_parameter("base_color", Color(0.06, 0.07, 0.09, 0.88))
		sm_g.set_shader_parameter("accent_color", Color(0.12, 0.78, 0.52, 1.0))
		sm_g.set_shader_parameter("outline_color", Color(0.15, 0.22, 0.26, 0.85))
		sm_g.set_shader_parameter("pedal_width", 0.425)
		sm_g.set_shader_parameter("pedal_height", 0.481)
		sm_g.set_shader_parameter("radius", 0.032)
		sm_g.set_shader_parameter("outline_width", 0.008)
		sm_g.set_shader_parameter("pedal_center", Vector2(0.5, 0.5))
		cr_gas.material = sm_g
	_grupo_conduccion.add_child(cr_gas)
	_panel_gas = cr_gas

	# ── 5. GRUPO MODO GANCHO (DOS JOYSTICKS + ICONOS) ───────────────────────
	_grupo_gancho = Control.new()
	_grupo_gancho.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_grupo_gancho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grupo_gancho)

	var joy_mat_base: ShaderMaterial = null
	if ResourceLoader.exists(SHADER_JOY):
		joy_mat_base = ShaderMaterial.new()
		joy_mat_base.shader = load(SHADER_JOY) as Shader

	_ji_rect = _crear_joystick_con_iconos(
		Control.PRESET_BOTTOM_LEFT, Vector2(64, -534), Vector2(470, 470),
		joy_mat_base.duplicate() as ShaderMaterial if joy_mat_base else null,
		"GANCHO",
		DIR_ICOS + "ico_gancho_subir.svg",
		DIR_ICOS + "ico_gancho_bajar.svg",
		DIR_ICOS + "ico_rotar_izq.svg",
		DIR_ICOS + "ico_rotar_der.svg",
		_grupo_gancho
	)

	_jd_rect = _crear_joystick_con_iconos(
		Control.PRESET_BOTTOM_RIGHT, Vector2(-534, -534), Vector2(470, 470),
		joy_mat_base.duplicate() as ShaderMaterial if joy_mat_base else null,
		"BRAZO",
		DIR_ICOS + "ico_brazo_subir.svg",
		DIR_ICOS + "ico_brazo_bajar.svg",
		DIR_ICOS + "ico_brazo_recoger.svg",
		DIR_ICOS + "ico_brazo_estirar.svg",
		_grupo_gancho
	)

	# ── 6. BOTÓN CENTRAL INFERIOR DE APRETAR / SOLTAR GANCHO ────────────────
	btn_agarrar = Button.new()
	btn_agarrar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	btn_agarrar.offset_left = -280; btn_agarrar.offset_right = 280
	btn_agarrar.offset_top = -114; btn_agarrar.offset_bottom = -30
	btn_agarrar.text = "ACERCA EL GANCHO AL CONTENEDOR"
	btn_agarrar.add_theme_font_size_override("font_size", 22)
	if fuente_mod: btn_agarrar.add_theme_font_override("font", fuente_mod)
	btn_agarrar.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(DIR_ICOS + "ico_gancho.svg"):
		btn_agarrar.icon = load(DIR_ICOS + "ico_gancho.svg") as Texture2D
		btn_agarrar.expand_icon = true
	_estilar_btn(btn_agarrar, C_BG_BTN, C_AMBER, C_AMBER)
	btn_agarrar.pressed.connect(func(): agarrar_soltar_pressed.emit())
	add_child(btn_agarrar)
	_zonas_ui_bloqueo.append(btn_agarrar)


func _crear_joystick_con_iconos(preset: int, offset_tl: Vector2, tam: Vector2, smat: ShaderMaterial, titulo: String, ico_arriba: String, ico_abajo: String, ico_izq: String, ico_der: String, parent_node: Control) -> ColorRect:
	var wrap := Control.new()
	wrap.set_anchors_and_offsets_preset(preset)
	wrap.offset_left = offset_tl.x
	wrap.offset_top = offset_tl.y
	wrap.offset_right = offset_tl.x + tam.x
	wrap.offset_bottom = offset_tl.y + tam.y
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_node.add_child(wrap)

	var joy := ColorRect.new()
	joy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	joy.color = Color(1, 1, 1, 1)
	joy.mouse_filter = Control.MOUSE_FILTER_STOP
	if smat:
		joy.material = smat
		smat.set_shader_parameter("joy_position", Vector2(0.5, 0.5))
		smat.set_shader_parameter("limit_pulse", 0.0)
		smat.set_shader_parameter("run_mode", 0.0)
	wrap.add_child(joy)

	var lbl := Label.new()
	lbl.text = titulo
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	lbl.offset_left = -120; lbl.offset_right = 120
	lbl.offset_top = -42; lbl.offset_bottom = -4
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", C_AMBER)
	if ResourceLoader.exists(FUENTE_MOD):
		lbl.add_theme_font_override("font", load(FUENTE_MOD))
	wrap.add_child(lbl)

	var sz_i := 64.0
	var cx := tam.x * 0.5
	var cy := tam.y * 0.5
	var r_off := tam.x * 0.37
	_agregar_icono_dir(wrap, ico_arriba, Vector2(cx - sz_i * 0.5, cy - r_off - sz_i * 0.5), sz_i)
	_agregar_icono_dir(wrap, ico_abajo,  Vector2(cx - sz_i * 0.5, cy + r_off - sz_i * 0.5), sz_i)
	_agregar_icono_dir(wrap, ico_izq,    Vector2(cx - r_off - sz_i * 0.5, cy - sz_i * 0.5), sz_i)
	_agregar_icono_dir(wrap, ico_der,    Vector2(cx + r_off - sz_i * 0.5, cy - sz_i * 0.5), sz_i)
	return joy


func _agregar_icono_dir(parent_c: Control, ruta: String, pos: Vector2, sz: float) -> void:
	if not ResourceLoader.exists(ruta):
		return
	var tr := TextureRect.new()
	tr.texture = load(ruta) as Texture2D
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = pos
	tr.size = Vector2(sz, sz)
	tr.modulate = Color(1, 1, 1, 0.85)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_c.add_child(tr)


func _crear_btn_icono(ruta_svg: String, tooltip: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(118, 98)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = tooltip
	b.focus_mode = Control.FOCUS_NONE
	if ResourceLoader.exists(ruta_svg):
		b.icon = load(ruta_svg) as Texture2D
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _set_reversa(rev: bool) -> void:
	if marcha_reversa != rev and is_instance_valid(_sfx_ui):
		_sfx_ui.play()
	marcha_reversa = rev
	_estilar_toggle(_btn_d, not rev)
	_estilar_toggle(_btn_r, rev)


func _punto_sobre_ui(pos: Vector2) -> bool:
	for c in _zonas_ui_bloqueo:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(pos):
			return true
	# Incluir siempre volante (contenedor fijo sin rotar), pedales y joysticks para que NUNCA roten la cámara
	for ctrl in [_panel_vol, _panel_gas, _panel_freno, _ji_rect, _jd_rect]:
		if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
			if ctrl.get_global_rect().grow(24.0).has_point(pos):
				return true
	return false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		_manejar_toque(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_manejar_arrastre(event.index, event.position)
	elif event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		# Evitar doble captura si ya hay un dedo táctil operando un control
		var hay_touch_activo := (_vol_dedo >= 0 or _gas_dedo >= 0 or _freno_dedo >= 0 or _ji_dedo >= 0 or _jd_dedo >= 0)
		if event.pressed and hay_touch_activo and event.button_index == MOUSE_BUTTON_LEFT:
			return
		_manejar_toque(-2 if event.button_index == MOUSE_BUTTON_LEFT else -3, event.position, event.pressed)
	elif event is InputEventMouseMotion:
		if _vol_dedo == -2 or _gas_dedo == -2 or _freno_dedo == -2 or _ji_dedo == -2 or _jd_dedo == -2 or _cam_dedo == -2:
			_manejar_arrastre(-2, event.position)
		elif _cam_dedo == -3:
			_manejar_arrastre(-3, event.position)


func _manejar_toque(id: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		if id == -3:
			# Clic derecho siempre orbita cámara
			_cam_dedo = id
			_cam_pos_prev = pos
			return
		var capturado := false
		if not modo_gancho:
			var rect_vol := _panel_vol.get_global_rect() if is_instance_valid(_panel_vol) else _volante_tex.get_global_rect()
			if rect_vol.has_point(pos):
				if _vol_dedo == -1:
					_vol_dedo = id
					var c := rect_vol.get_center()
					_vol_ang_prev = (pos - c).angle()
				capturado = true
			elif _panel_gas.get_global_rect().has_point(pos):
				if _gas_dedo == -1:
					_gas_dedo = id
					pedal_gas = _calc_pedal(_panel_gas, pos)
					_set_pedal_amount(_panel_gas, pedal_gas)
				capturado = true
			elif _panel_freno.get_global_rect().has_point(pos):
				if _freno_dedo == -1:
					_freno_dedo = id
					pedal_freno = _calc_pedal(_panel_freno, pos)
					_set_pedal_amount(_panel_freno, pedal_freno)
				capturado = true
		else:
			if _ji_rect.get_global_rect().has_point(pos):
				if _ji_dedo == -1:
					_ji_dedo = id
					joy_izq = _calc_joy(_ji_rect, pos)
					_actualizar_shader_joy(_ji_rect, joy_izq)
				capturado = true
			elif _jd_rect.get_global_rect().has_point(pos):
				if _jd_dedo == -1:
					_jd_dedo = id
					joy_der = _calc_joy(_jd_rect, pos)
					_actualizar_shader_joy(_jd_rect, joy_der)
				capturado = true

		# Si tocó fuera de TODOS los controles y joysticks, iniciar órbita de cámara
		if not capturado and _cam_dedo == -1 and not _punto_sobre_ui(pos):
			_cam_dedo = id
			_cam_pos_prev = pos
	else:
		if id == _vol_dedo:
			_vol_dedo = -1
		if id == _gas_dedo:
			_gas_dedo = -1; pedal_gas = 0.0
			_set_pedal_amount(_panel_gas, 0.0)
		if id == _freno_dedo:
			_freno_dedo = -1; pedal_freno = 0.0
			_set_pedal_amount(_panel_freno, 0.0)
		if id == _ji_dedo:
			_ji_dedo = -1; joy_izq = Vector2.ZERO
			_actualizar_shader_joy(_ji_rect, Vector2.ZERO)
		if id == _jd_dedo:
			_jd_dedo = -1; joy_der = Vector2.ZERO
			_actualizar_shader_joy(_jd_rect, Vector2.ZERO)
		if id == _cam_dedo:
			_cam_dedo = -1


func _manejar_arrastre(id: int, pos: Vector2) -> void:
	if id == _cam_dedo:
		var delta_p := pos - _cam_pos_prev
		_cam_pos_prev = pos
		camara_orbitada.emit(delta_p)
		return
	if not modo_gancho:
		if id == _vol_dedo:
			var rect_vol := _panel_vol.get_global_rect() if is_instance_valid(_panel_vol) else _volante_tex.get_global_rect()
			var c := rect_vol.get_center()
			var v_dedo := pos - c
			# Zona muerta central para evitar saltos de 180° al pasar el dedo sobre el eje
			if v_dedo.length() < 28.0:
				return
			var ang := v_dedo.angle()
			var delta_a := wrapf(ang - _vol_ang_prev, -PI, PI)
			_vol_ang_prev = ang
			direccion_volante = clampf(direccion_volante + delta_a / 2.2, -1.0, 1.0)
			if is_instance_valid(_volante_tex):
				_volante_tex.pivot_offset = _volante_tex.size * 0.5
				_volante_tex.rotation = direccion_volante * 2.2
		elif id == _gas_dedo:
			pedal_gas = _calc_pedal(_panel_gas, pos)
			_set_pedal_amount(_panel_gas, pedal_gas)
		elif id == _freno_dedo:
			pedal_freno = _calc_pedal(_panel_freno, pos)
			_set_pedal_amount(_panel_freno, pedal_freno)
	else:
		if id == _ji_dedo:
			joy_izq = _calc_joy(_ji_rect, pos)
			_actualizar_shader_joy(_ji_rect, joy_izq)
		elif id == _jd_dedo:
			joy_der = _calc_joy(_jd_rect, pos)
			_actualizar_shader_joy(_jd_rect, joy_der)


func _process(delta: float) -> void:
	if not modo_gancho and _vol_dedo == -1 and absf(direccion_volante) > 0.005:
		direccion_volante = move_toward(direccion_volante, 0.0, delta * 3.2)
		if is_instance_valid(_volante_tex):
			_volante_tex.rotation = direccion_volante * 2.2


func _calc_pedal(ctrl: Control, pos_global: Vector2) -> float:
	var rel_y := (pos_global.y - ctrl.global_position.y) / maxf(1.0, ctrl.size.y)
	return clampf(0.35 + rel_y * 0.65, 0.35, 1.0)


func _set_pedal_amount(ctrl: Control, val: float) -> void:
	if is_instance_valid(ctrl) and ctrl.material is ShaderMaterial:
		(ctrl.material as ShaderMaterial).set_shader_parameter("amount", val)


func _calc_joy(rect: ColorRect, pos_global: Vector2) -> Vector2:
	var c := rect.size * 0.5
	var diff := (pos_global - rect.global_position) - c
	var lim := rect.size.x * 0.34
	return diff.limit_length(lim) / lim


func _actualizar_shader_joy(rect: ColorRect, dir: Vector2) -> void:
	if not is_instance_valid(rect) or not (rect.material is ShaderMaterial):
		return
	var sm := rect.material as ShaderMaterial
	sm.set_shader_parameter("joy_position", Vector2(0.5, 0.5) + dir * 0.30)
	sm.set_shader_parameter("limit_pulse", clampf((dir.length() - 0.85) / 0.15, 0.0, 1.0))


func _estilar_glass(p: PanelContainer, bg: Color, border: Color, rad: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(rad)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb.shadow_size = 8
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 10; sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)


func _estilar_toggle(b: Button, activo: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.20, 0.24, 0.94) if activo else C_BG_BTN
	sb.border_color = C_AMBER if activo else C_BORDER_FROST
	sb.set_border_width_all(1)
	if activo:
		sb.border_width_bottom = 2
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 5
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)


func _estilar_btn(b: Button, bg: Color, border: Color, border_pressed: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(1); sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_size = 5
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 8; sb.content_margin_bottom = 8
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg.lightened(0.08)
	b.add_theme_stylebox_override("hover", sb_h)
	var sb_p := sb.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.18, 0.20, 0.24, 0.94)
	sb_p.border_color = border_pressed
	sb_p.border_width_bottom = 2
	b.add_theme_stylebox_override("pressed", sb_p)
	var sb_d := sb.duplicate() as StyleBoxFlat
	sb_d.bg_color = Color(0.06, 0.07, 0.08, 0.60)
	sb_d.border_color = Color(0.45, 0.48, 0.52, 0.22)
	b.add_theme_stylebox_override("disabled", sb_d)
	b.add_theme_color_override("font_color", C_TEXT_PRIMARY)
	b.add_theme_color_override("font_disabled_color", C_TEXT_MUTED)
