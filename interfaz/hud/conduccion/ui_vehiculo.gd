# ui_vehiculo.gd
extends CanvasLayer

@export var vehiculo_path: NodePath

# --- VARIABLES DE ESTADO ---
var _iv_cache: Node = null
var _gv_cache: Node = null

func _get_iv() -> Node:
	if is_instance_valid(_iv_cache):
		return _iv_cache
	if is_inside_tree():
		_iv_cache = get_node_or_null("/root/InputVehiculo")
	return _iv_cache

func _get_gv() -> Node:
	if is_instance_valid(_gv_cache):
		return _gv_cache
	if is_inside_tree():
		_gv_cache = get_node_or_null("/root/GestorVehiculos")
	return _gv_cache

var vehiculo: RigidBody3D
var _motor_ref: Node
const COOLDOWN_CAMARA_MS: int = 180
var _ultimo_cambio_camara_ms: int = -10000
var _motor_activo: bool = false
var _freno_mano_activo: bool = false
var _baul_abierto: bool = false
var _menu_desplegado: bool = false
var _ultimo_toggle_menu_ms: int = 0
const COOLDOWN_MENU_MS: int = 400
var _anim_player_baul: AnimationPlayer
var _audio_motor_baul: AudioStreamPlayer3D

# --- NODOS DE UI ---
@onready var label_marcha     = find_child("DisplayMarcha", true, false)
@onready var boton_motor      = (find_child("BtnEncender", true, false) if find_child("BtnEncender", true, false) else find_child("BotonMotor", true, false)) as Button
@onready var btn_delante      = find_child("BtnDelante", true, false) as Button
@onready var btn_neutro       = find_child("BtnNeutro", true, false) as Button
@onready var btn_reversa      = find_child("BtnReversa", true, false) as Button
@onready var boton_freno_motor = find_child("BtnFrenoMotor", true, false) as Button
@onready var boton_freno_mano = find_child("BotonFrenoMano", true, false) as Button
@onready var boton_baul       = find_child("BotonBaul", true, false) as Button
@onready var boton_salir      = find_child("BotonSalir", true, false) as Button
@onready var boton_camara     = find_child("BotonCamara", true, false) as Button
@onready var boton_dir_izq    = find_child("BtnDir_izq", true, false) as Button
@onready var boton_dir_der    = find_child("BtnDir_der", true, false) as Button
@onready var boton_bocina     = find_child("Bocina", true, false) as Button
@onready var boton_emergencia = find_child("BtnEmergencia", true, false) as Button
@onready var boton_luces      = find_child("BtnLuces", true, false) as Button
@onready var boton_crucero    = find_child("BtnCrucero", true, false) as Button
@onready var boton_plumillas  = find_child("BtnLimpiabrisas", true, false) as Button
@onready var boton_remolque   = find_child("BtnDesengancharCabina", true, false) as Button
@onready var boton_diferencial = find_child("BtnDiferencial", true, false) as Button
@onready var boton_toggle_gps  = find_child("BtnToggleGPS", true, false) as Button
@onready var boton_cerrar_menu = find_child("BtnCerrarMenu", true, false) as Button
@onready var testigo_motor     = find_child("TestigoMotor", true, false) as Label
@onready var testigo_fmano     = find_child("TestigoFrenoMano", true, false) as Label
@onready var testigo_crucero   = find_child("TestigoCrucero", true, false) as Label
@onready var testigo_luces     = find_child("TestigoLuces", true, false) as Label

var _crucero_activo: bool = false
var _vel_crucero_kmh: float = 0.0
var _luces_activas: bool = true
var _emergencia_activa: bool = false
var _dir_izq_activa: bool = false
var _dir_der_activa: bool = false
var _tween_dir_izq: Tween = null
var _tween_dir_der: Tween = null
var _tween_emergencia: Tween = null
var _plumillas_activas: bool = false
var _diferencial_activo: bool = false
var _gps_visible: bool = true


# --- REFERENCIA A DIRECCIONALES DEL VEHÍCULO ---
var _direccionales: Node = null
var _bocina_ref: Node = null

# --- OPACIDAD Y MODO CINE / GRABACIÓN ---
const OPACIDAD_PRESETS: Array[float] = [1.0, 0.50, 0.20, 0.0]
var _indice_preset_opacidad: int = 0
var _opacidad_actual: float = 1.0
var _tiempo_presion_ocultar_ms: int = 0
var _tween_opacidad: Tween = null
var _tween_toast: Tween = null

@onready var boton_ocultar_hud: Button        = find_child("BotonOcultarHUD", true, false) as Button
@onready var boton_restaurar_hud: Button      = find_child("BotonRestaurarHUD", true, false) as Button
@onready var panel_opacidad_hud: Control      = find_child("PanelOpacidadHUD", true, false) as Control
@onready var slider_opacidad: HSlider         = find_child("SliderOpacidadHUD", true, false) as HSlider
@onready var label_porcentaje_opacidad: Label = find_child("LabelPorcentajeOpacidad", true, false) as Label
@onready var label_toast_hud: Label           = find_child("LabelToastHUD", true, false) as Label

# Menú desplegable
@onready var tab_menu         = find_child("TabMenu", true, false)
@onready var panel_contenido  = find_child("PanelContenido", true, false)

# Nuevo selector de marchas con 4 botones
@onready var selector_marchas = find_child("PanelMarchas", true, false)
@onready var boton_modo_crucero = find_child("BtnModoCrucero", true, false) as Button
@onready var volante_control  = find_child("Volante", true, false)
@onready var zona_direccion: Control = find_child("ZonaDireccion", true, false) as Control
@onready var zona_pedales: Control   = find_child("ZonaPedales", true, false) as Control

# Shader para botones
@export var color_boton_activo: Color = Color.YELLOW
@export var color_boton_inactivo: Color = Color.WHITE
@export var brillo_boton_activo: float = 1.4

# Configuración del menú desplegable
@export var duracion_animacion: float = 0.25

# Velocímetro
@export var velocidad_maxima: float = 180.0
@export var rpm_maxima: float = 3200.0
@onready var _velo_rect:    ColorRect   = find_child("VeloRect", true, false) as ColorRect
@onready var _label_vel:    Label       = find_child("LabelVel", true, false) as Label
@onready var _label_rpm:    Label       = find_child("LabelRPM", true, false) as Label
@onready var _bar_rpm:      ProgressBar = find_child("ProgressBarRPM", true, false) as ProgressBar
@onready var _bar_gas:      ProgressBar = find_child("ProgressBarGas", true, false) as ProgressBar
@onready var _label_gas:    Label       = find_child("LabelGas", true, false) as Label

# Medidor de combustible
@onready var _comb_rect:   ColorRect = find_child("FuelBarRect", true, false) as ColorRect

# GPS HUD
@onready var _panel_gps:     PanelContainer = find_child("PanelGPSHUD", true, false) as PanelContainer
@onready var _gps_viewport:  SubViewport    = find_child("SubViewport_GPS", true, false) as SubViewport
@onready var _gps_camera:    Camera3D       = find_child("CameraGPSHUD", true, false) as Camera3D
@onready var _icono_veh_gps: Label          = find_child("IconoVehiculo", true, false) as Label
var _linea_gps_hud: Line2D                  = null
var _linea_gps_hud_borde: Line2D            = null
var _gps_hud_yaw: float                     = 0.0
var _gps_hud_yaw_init: bool                 = false
var _gps_road_scan_timer: float             = 0.0
var _modal_mapa_grande: CanvasLayer         = null
var _cel_ui_ref: Node                       = null

# ════════════════════════════════════════════════════════════════════
#  INICIALIZACIÓN
# ════════════════════════════════════════════════════════════════════

func _ready() -> void:
	self.visible = false
	visibility_changed.connect(_on_visibility_changed)

	# Localizar el vehículo
	if vehiculo_path and not vehiculo_path.is_empty():
		vehiculo = get_node(vehiculo_path)
	elif get_parent() is RigidBody3D:
		vehiculo = get_parent()

	if vehiculo:
		_motor_ref = vehiculo.get_node_or_null("Motor")
		if not _motor_ref:
			push_warning("UIVehiculo: No se encontró el nodo 'Motor' en el vehículo.")
		_anim_player_baul = vehiculo.get_node_or_null("AnimationPlayer") as AnimationPlayer
		_audio_motor_baul = vehiculo.get_node_or_null("Motor_encendido_baul") as AudioStreamPlayer3D

	# Aplicar shader a los botones
	_aplicar_shader_botones()
	_sincronizar_estado_motor()
	_configurar_gps_hud_inicial()
	_crear_boton_chat_vehiculo()

	# Conectar controles táctiles/click
	if boton_camara:
		if not boton_camara.pressed.is_connected(_on_cambiar_camara):
			boton_camara.pressed.connect(_on_cambiar_camara)

	if boton_motor:
		boton_motor.visible = true
		boton_motor.mouse_filter = Control.MOUSE_FILTER_STOP
		if not boton_motor.has_method("_on_boton_pulsado"):
			if not boton_motor.pressed.is_connected(_on_boton_motor_pressed):
				boton_motor.pressed.connect(_on_boton_motor_pressed)

	if boton_freno_motor:
		boton_freno_motor.mouse_filter = Control.MOUSE_FILTER_STOP
		if not boton_freno_motor.has_method("on_buton_pressed"):
			if not boton_freno_motor.toggled.is_connected(_on_freno_motor_toggled):
				boton_freno_motor.toggled.connect(_on_freno_motor_toggled)

	if not (selector_marchas and selector_marchas.has_method("_on_marcha_seleccionada")):
		if btn_delante and not btn_delante.pressed.is_connected(_cambiar_marcha_directa.bind("D")):
			btn_delante.pressed.connect(_cambiar_marcha_directa.bind("D"))
		if btn_neutro and not btn_neutro.pressed.is_connected(_cambiar_marcha_directa.bind("N")):
			btn_neutro.pressed.connect(_cambiar_marcha_directa.bind("N"))
		if btn_reversa and not btn_reversa.pressed.is_connected(_cambiar_marcha_directa.bind("R")):
			btn_reversa.pressed.connect(_cambiar_marcha_directa.bind("R"))

	if boton_freno_mano:
		if not boton_freno_mano.toggled.is_connected(_on_boton_freno_mano_toggled):
			boton_freno_mano.toggled.connect(_on_boton_freno_mano_toggled)

	if boton_baul:
		if not boton_baul.pressed.is_connected(_toggle_baul):
			boton_baul.pressed.connect(_toggle_baul)

	if boton_salir:
		# Conectar al evento `pressed` para manejar clicks/taps de forma fiable
		if not boton_salir.pressed.is_connected(_on_boton_salir):
			boton_salir.pressed.connect(_on_boton_salir)
	
	# Conectar botón de centrar volante
	if boton_modo_crucero and not boton_modo_crucero.toggled.is_connected(_on_crucero_toggled):
		boton_modo_crucero.toggled.connect(_on_crucero_toggled)
	
	# Conectar botones de direccionales
	if boton_dir_izq:
		if not boton_dir_izq.pressed.is_connected(_on_direccional_izquierda):
			boton_dir_izq.pressed.connect(_on_direccional_izquierda)
	if boton_dir_der:
		if not boton_dir_der.pressed.is_connected(_on_direccional_derecha):
			boton_dir_der.pressed.connect(_on_direccional_derecha)
	# Conectar botón de bocina (presionar/soltar nativo sin doble disparo táctil)
	if boton_bocina:
		if not boton_bocina.button_down.is_connected(_on_bocina_down):
			boton_bocina.button_down.connect(_on_bocina_down)
		if not boton_bocina.button_up.is_connected(_on_bocina_up):
			boton_bocina.button_up.connect(_on_bocina_up)

	# Conectar nuevos botones de consola y cabina
	if boton_emergencia and not boton_emergencia.toggled.is_connected(_on_emergencia_toggled):
		boton_emergencia.toggled.connect(_on_emergencia_toggled)
	if boton_luces and not boton_luces.pressed.is_connected(_alternar_luces_vehiculo):
		boton_luces.pressed.connect(_alternar_luces_vehiculo)
	if boton_crucero and not boton_crucero.toggled.is_connected(_on_crucero_toggled):
		boton_crucero.toggled.connect(_on_crucero_toggled)
	if boton_plumillas and not boton_plumillas.toggled.is_connected(_on_plumillas_toggled):
		boton_plumillas.toggled.connect(_on_plumillas_toggled)
	if boton_remolque and not boton_remolque.pressed.is_connected(_on_remolque_cabina_pressed):
		boton_remolque.pressed.connect(_on_remolque_cabina_pressed)
	if boton_diferencial and not boton_diferencial.toggled.is_connected(_on_diferencial_toggled):
		boton_diferencial.toggled.connect(_on_diferencial_toggled)
	if boton_toggle_gps and not boton_toggle_gps.pressed.is_connected(_on_toggle_gps_pressed):
		boton_toggle_gps.pressed.connect(_on_toggle_gps_pressed)
	if boton_cerrar_menu and not boton_cerrar_menu.pressed.is_connected(_cerrar_menu_cabina):
		boton_cerrar_menu.pressed.connect(_cerrar_menu_cabina)


	# Crear/registrar botón 'Puertas' dentro de BotonesVehiculo y contenedor dinámico
	# (si no existen, se crean en tiempo de ejecución)
	var botones_vehiculo = panel_contenido.find_child("BotonesVehiculo", true, false) if panel_contenido else null
	if botones_vehiculo:
		var btn_puertas = botones_vehiculo.get_node_or_null("BotonPuertas")
		if not btn_puertas:
			btn_puertas = Button.new()
			btn_puertas.name = "BotonPuertas"
			btn_puertas.text = "Puertas"
			# Intentar asignar script especializado si existe
			var bp_script = load("res://interfaz/hud/conduccion/botonpuertas.gd")
			if bp_script:
				btn_puertas.set_script(bp_script)
			botones_vehiculo.add_child(btn_puertas)
		else:
			# Si el botón ya existe, asegurar que tenga el script
			if not btn_puertas.get_script():
				var bp_script = load("res://interfaz/hud/conduccion/botonpuertas.gd")
				if bp_script:
					btn_puertas.set_script(bp_script)
		if not btn_puertas.pressed.is_connected(_on_boton_puertas_pressed):
			btn_puertas.pressed.connect(_on_boton_puertas_pressed)

	# Configurar menú desplegable
	_configurar_menu_desplegable()
	
	# Configurar opacidad y modo cine
	_configurar_opacidad_hud()

	# Conectar Modo PC desde SettingsManager
	_desactivar_foco_botones_hud(self)
	var sm := get_node_or_null("/root/SettingsManager")
	if sm:
		if sm.has_signal("modo_pc_cambiado") and not sm.modo_pc_cambiado.is_connected(aplicar_modo_pc):
			sm.modo_pc_cambiado.connect(aplicar_modo_pc)
		if sm.has_signal("escala_atajos_pc_cambiada") and not sm.escala_atajos_pc_cambiada.is_connected(aplicar_escala_atajos_pc):
			sm.escala_atajos_pc_cambiada.connect(aplicar_escala_atajos_pc)
		aplicar_modo_pc(bool(sm.get("modo_pc")))

func _desactivar_foco_botones_hud(nodo: Node) -> void:
	if nodo is BaseButton:
		(nodo as BaseButton).focus_mode = Control.FOCUS_NONE
	for ch in nodo.get_children():
		_desactivar_foco_botones_hud(ch)

func aplicar_modo_pc(activo: bool) -> void:
	if activo:
		_desactivar_foco_botones_hud(self)
		var vp_f := get_viewport()
		if vp_f:
			var fo := vp_f.gui_get_focus_owner()
			if fo is BaseButton:
				fo.release_focus()
		if zona_direccion:
			zona_direccion.visible = false
			zona_direccion.process_mode = Node.PROCESS_MODE_DISABLED
		if zona_pedales:
			zona_pedales.visible = false
			zona_pedales.process_mode = Node.PROCESS_MODE_DISABLED
		if tab_menu:
			tab_menu.visible = false
		if boton_camara:
			boton_camara.visible = false
		if boton_salir:
			boton_salir.visible = false
		_cerrar_menu_cabina()
		_apagar_bocina()
	else:
		if zona_direccion:
			zona_direccion.visible = true
			zona_direccion.process_mode = Node.PROCESS_MODE_INHERIT
		if zona_pedales:
			zona_pedales.visible = true
			zona_pedales.process_mode = Node.PROCESS_MODE_INHERIT
		if tab_menu:
			tab_menu.visible = true
		if boton_camara:
			boton_camara.visible = true
		if boton_salir:
			boton_salir.visible = true
	_actualizar_barra_teclas_pc(activo)

var _barra_teclas_pc: Control = null
var _pc_tiles: Dictionary = {}
var _pc_keycaps: Dictionary = {}
var _pc_marchas_lbls: Dictionary = {}
var _pc_style_idle: StyleBoxFlat = null
var _pc_style_active: StyleBoxFlat = null
var _pc_style_danger: StyleBoxFlat = null
var _pc_keycap_idle: StyleBoxFlat = null
var _pc_keycap_active: StyleBoxFlat = null

func _es_modo_pc() -> bool:
	var sm := get_node_or_null("/root/SettingsManager")
	return sm != null and bool(sm.get("modo_pc"))

func _en_campo_texto() -> bool:
	var vp := get_viewport()
	if not vp:
		return false
	var focus := vp.gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit

func _asegurar_estilos_hud_pc() -> void:
	if _pc_style_idle:
		return
	_pc_style_idle = StyleBoxFlat.new()
	_pc_style_idle.bg_color = Color(0.06, 0.07, 0.08, 0.86)
	_pc_style_idle.border_color = Color(0.78, 0.81, 0.85, 0.22)
	_pc_style_idle.set_border_width_all(1)
	_pc_style_idle.set_corner_radius_all(9)
	_pc_style_idle.content_margin_left = 7.0
	_pc_style_idle.content_margin_right = 7.0
	_pc_style_idle.content_margin_top = 6.0
	_pc_style_idle.content_margin_bottom = 5.0
	_pc_style_idle.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	_pc_style_idle.shadow_size = 4

	_pc_style_active = _pc_style_idle.duplicate() as StyleBoxFlat
	_pc_style_active.bg_color = Color(0.18, 0.14, 0.06, 0.92)
	_pc_style_active.border_color = Color(0.88, 0.68, 0.28, 0.95)
	_pc_style_active.set_border_width_all(2)

	_pc_style_danger = _pc_style_idle.duplicate() as StyleBoxFlat
	_pc_style_danger.bg_color = Color(0.20, 0.07, 0.07, 0.92)
	_pc_style_danger.border_color = Color(0.78, 0.28, 0.26, 0.95)
	_pc_style_danger.set_border_width_all(2)

	_pc_keycap_idle = StyleBoxFlat.new()
	_pc_keycap_idle.bg_color = Color(0.10, 0.11, 0.13, 0.92)
	_pc_keycap_idle.border_color = Color(0.78, 0.81, 0.85, 0.28)
	_pc_keycap_idle.set_border_width_all(1)
	_pc_keycap_idle.set_corner_radius_all(5)
	_pc_keycap_idle.content_margin_left = 5.0
	_pc_keycap_idle.content_margin_right = 5.0
	_pc_keycap_idle.content_margin_top = 2.0
	_pc_keycap_idle.content_margin_bottom = 2.0

	_pc_keycap_active = _pc_keycap_idle.duplicate() as StyleBoxFlat
	_pc_keycap_active.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	_pc_keycap_active.border_color = Color(0.98, 0.86, 0.56, 1.0)

func _cargar_tex_pc(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		return load(ruta) as Texture2D
	if ruta.ends_with(".svg") and FileAccess.file_exists(ruta):
		var f := FileAccess.open(ruta, FileAccess.READ)
		if f:
			var svg_txt := f.get_as_text()
			var img := Image.new()
			if img.load_svg_from_string(svg_txt, 1.0) == OK:
				return ImageTexture.create_from_image(img)
	return null

func _crear_tile_icono_pc(id: String, icon_path: String, tecla: String, fuente: Font, es_peligro: bool = false) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "TilePC_" + id
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(58, 66)
	panel.add_theme_stylebox_override("panel", _pc_style_idle)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 3)

	var tex := _cargar_tex_pc(icon_path)
	if tex:
		var icon := TextureRect.new()
		icon.name = "Icono"
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(30, 30)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(icon)
	else:
		var fallback := Label.new()
		fallback.name = "Icono"
		fallback.text = id.left(3).to_upper()
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.custom_minimum_size = Vector2(28, 28)
		fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if fuente:
			fallback.add_theme_font_override("font", fuente)
		fallback.add_theme_font_size_override("font_size", 11)
		fallback.add_theme_color_override("font_color", Color(0.86, 0.89, 0.92, 0.95))
		vbox.add_child(fallback)

	var badge := PanelContainer.new()
	badge.name = "Tecla"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _pc_keycap_idle)
	var lbl := Label.new()
	lbl.text = tecla
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fuente:
		lbl.add_theme_font_override("font", fuente)
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.62, 0.60, 0.98) if es_peligro else Color(0.92, 0.94, 0.96, 0.95))
	badge.add_child(lbl)
	vbox.add_child(badge)

	panel.add_child(vbox)
	_pc_tiles[id] = {"panel": panel, "danger": es_peligro}
	return panel

func _crear_keycap_wasd(id: String, texto: String, fuente: Font, ancho: float = 34.0, numero_arriba: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(ancho, 38.0 if not numero_arriba.is_empty() else 32.0)
	p.add_theme_stylebox_override("panel", _pc_keycap_idle)
	var lbl := Label.new()
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fuente:
		lbl.add_theme_font_override("font", fuente)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96, 0.95))
	if not numero_arriba.is_empty():
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 0)
		var lbl_num := Label.new()
		lbl_num.text = numero_arriba
		lbl_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if fuente:
			lbl_num.add_theme_font_override("font", fuente)
		lbl_num.add_theme_font_size_override("font_size", 9)
		lbl_num.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
		vb.add_child(lbl_num)
		vb.add_child(lbl)
		p.add_child(vb)
	else:
		p.add_child(lbl)
	_pc_keycaps[id] = {"panel": p, "label": lbl}
	return p

func _actualizar_barra_teclas_pc(activo: bool) -> void:
	if not activo:
		if is_instance_valid(_barra_teclas_pc):
			_barra_teclas_pc.visible = false
		return

	if not is_instance_valid(_barra_teclas_pc):
		_asegurar_estilos_hud_pc()
		var fuente := load("res://recursos/fonts/Moderniz.otf") as Font

		var root_pc := Control.new()
		root_pc.name = "BarraTeclasPC"
		root_pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_pc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		# ── Cluster inferior izquierdo: WASD + Marchas (1-4) + Freno mano (SPC) ──
		var cluster_izq := HBoxContainer.new()
		cluster_izq.name = "ClusterIzqPC"
		cluster_izq.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cluster_izq.anchor_left = 0.0
		cluster_izq.anchor_top = 1.0
		cluster_izq.anchor_bottom = 1.0
		cluster_izq.offset_left = 24.0
		cluster_izq.offset_bottom = -36.0
		cluster_izq.offset_top = -114.0
		cluster_izq.add_theme_constant_override("separation", 10)
		cluster_izq.alignment = BoxContainer.ALIGNMENT_END

		# Mini panel WASD
		var wasd_card := PanelContainer.new()
		wasd_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wasd_card.add_theme_stylebox_override("panel", _pc_style_idle)
		var wasd_v := VBoxContainer.new()
		wasd_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wasd_v.alignment = BoxContainer.ALIGNMENT_CENTER
		wasd_v.add_theme_constant_override("separation", 4)
		var fila_w := HBoxContainer.new()
		fila_w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila_w.alignment = BoxContainer.ALIGNMENT_CENTER
		fila_w.add_child(_crear_keycap_wasd("W", "W", fuente))
		var fila_asd := HBoxContainer.new()
		fila_asd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila_asd.add_theme_constant_override("separation", 4)
		fila_asd.add_child(_crear_keycap_wasd("A", "A", fuente))
		fila_asd.add_child(_crear_keycap_wasd("S", "S", fuente))
		fila_asd.add_child(_crear_keycap_wasd("D", "D", fuente))
		wasd_v.add_child(fila_w)
		wasd_v.add_child(fila_asd)
		wasd_card.add_child(wasd_v)
		cluster_izq.add_child(wasd_card)

		# Mini panel Marchas P/R/N/D con teclas 1-4
		var marchas_card := PanelContainer.new()
		marchas_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marchas_card.add_theme_stylebox_override("panel", _pc_style_idle)
		var marchas_v := VBoxContainer.new()
		marchas_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marchas_v.alignment = BoxContainer.ALIGNMENT_CENTER
		marchas_v.add_theme_constant_override("separation", 4)

		var m_row := HBoxContainer.new()
		m_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_row.add_theme_constant_override("separation", 4)
		var nombres_m := ["P", "R", "N", "D"]
		for i in range(4):
			var ml := _crear_keycap_wasd("M_" + str(i), nombres_m[i], fuente, 30.0, str(i + 1))
			_pc_marchas_lbls[i] = _pc_keycaps["M_" + str(i)]
			m_row.add_child(ml)
		marchas_v.add_child(m_row)
		marchas_card.add_child(marchas_v)
		cluster_izq.add_child(marchas_card)

		# Tile Freno de mano (SPC)
		cluster_izq.add_child(_crear_tile_icono_pc("fmano", "res://interfaz/hud/conduccion/ico_freno_mano.svg", "SPC", fuente, true))
		root_pc.add_child(cluster_izq)

		# ── Dock inferior derecho/centro: Icono + Tecla para cada sistema ──
		var dock := HBoxContainer.new()
		dock.name = "DockAccionesPC"
		dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dock.anchor_left = 1.0
		dock.anchor_right = 1.0
		dock.anchor_top = 1.0
		dock.anchor_bottom = 1.0
		dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
		dock.offset_right = -24.0
		dock.offset_bottom = -36.0
		dock.offset_top = -104.0
		dock.add_theme_constant_override("separation", 6)

		const BASE_ICO := "res://interfaz/hud/conduccion/"
		var acciones_pc: Array = [
			["motor",      BASE_ICO + "ico_ignicion.svg",       "N", false],
			["fmotor",     BASE_ICO + "ico_freno_motor.svg",    "J", false],
			["dir_izq",    BASE_ICO + "ico_dir_izq.svg",        "Q", false],
			["dir_der",    BASE_ICO + "ico_dir_der.svg",        "E", false],
			["emergencia", BASE_ICO + "ico_emergencia.svg",     "G", true],
			["luces",      BASE_ICO + "ico_luces.svg",          "Z", false],
			["plumillas",  BASE_ICO + "ico_plumillas.svg",      "L", false],
			["crucero",    BASE_ICO + "ico_crucero.svg",        "C", false],
			["dif",        BASE_ICO + "ico_diferencial.svg",    "U", false],
			["bocina",     BASE_ICO + "ico_bocina_pc.svg",      "T", false],
			["camara",     BASE_ICO + "ico_camara_pc.svg",      "V", false],
			["mapa",       "res://recursos/botones/mapas.svg",  "M", false],
			["salir",      BASE_ICO + "ico_salir_vehiculo.svg", "F", true],
		]
		for a in acciones_pc:
			dock.add_child(_crear_tile_icono_pc(a[0], a[1], a[2], fuente, a[3]))

		root_pc.add_child(dock)
		add_child(root_pc)
		_barra_teclas_pc = root_pc
		cluster_izq.resized.connect(_reaplicar_escala_atajos_pc)
		dock.resized.connect(_reaplicar_escala_atajos_pc)

	_barra_teclas_pc.visible = visible
	call_deferred("_reaplicar_escala_atajos_pc")

func _reaplicar_escala_atajos_pc() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	var esc: float = clampf(float(sm.get("escala_atajos_pc")), 0.6, 1.6) if sm else 1.0
	aplicar_escala_atajos_pc(esc)

func aplicar_escala_atajos_pc(escala: float) -> void:
	if not is_instance_valid(_barra_teclas_pc):
		return
	var esc: float = clampf(escala, 0.6, 1.6)
	var cluster_izq := _barra_teclas_pc.get_node_or_null("ClusterIzqPC") as Control
	if is_instance_valid(cluster_izq):
		cluster_izq.pivot_offset = Vector2(0.0, cluster_izq.size.y)
		cluster_izq.scale = Vector2(esc, esc)
	var dock := _barra_teclas_pc.get_node_or_null("DockAccionesPC") as Control
	if is_instance_valid(dock):
		dock.pivot_offset = dock.size
		dock.scale = Vector2(esc, esc)

func _set_tile_activo_pc(id: String, activo: bool) -> void:
	if not _pc_tiles.has(id):
		return
	var entry: Dictionary = _pc_tiles[id]
	var panel: PanelContainer = entry["panel"]
	if not is_instance_valid(panel):
		return
	if activo:
		panel.add_theme_stylebox_override("panel", _pc_style_danger if bool(entry["danger"]) else _pc_style_active)
	else:
		panel.add_theme_stylebox_override("panel", _pc_style_idle)

func _set_keycap_activo_pc(entry: Dictionary, activo: bool) -> void:
	if entry.is_empty():
		return
	var p: PanelContainer = entry["panel"]
	var l: Label = entry["label"]
	if not is_instance_valid(p) or not is_instance_valid(l):
		return
	p.add_theme_stylebox_override("panel", _pc_keycap_active if activo else _pc_keycap_idle)
	l.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0) if activo else Color(0.92, 0.94, 0.96, 0.95))

func _actualizar_estado_hud_pc() -> void:
	if not is_instance_valid(_barra_teclas_pc) or not _barra_teclas_pc.visible:
		return
	var en_texto := _en_campo_texto()
	_set_keycap_activo_pc(_pc_keycaps.get("W", {}), not en_texto and (Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	_set_keycap_activo_pc(_pc_keycaps.get("A", {}), not en_texto and (Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)))
	_set_keycap_activo_pc(_pc_keycaps.get("S", {}), not en_texto and (Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)))
	_set_keycap_activo_pc(_pc_keycaps.get("D", {}), not en_texto and (Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)))

	var iv = _get_iv()
	var m_idx: int = int(iv.get("marcha_actual")) if is_instance_valid(iv) else 2
	for i in range(4):
		_set_keycap_activo_pc(_pc_marchas_lbls.get(i, {}), m_idx == i)

	_set_tile_activo_pc("fmano", is_instance_valid(iv) and bool(iv.get("freno_mano")))
	_set_tile_activo_pc("motor", _motor_activo)
	_set_tile_activo_pc("fmotor", is_instance_valid(iv) and bool(iv.get("freno_motor")))
	_set_tile_activo_pc("dir_izq", _dir_izq_activa)
	_set_tile_activo_pc("dir_der", _dir_der_activa)
	_set_tile_activo_pc("emergencia", _emergencia_activa)
	_set_tile_activo_pc("luces", _luces_activas)
	_set_tile_activo_pc("plumillas", _plumillas_activas)
	_set_tile_activo_pc("crucero", _crucero_activo)
	_set_tile_activo_pc("dif", _diferencial_activo)
	_set_tile_activo_pc("bocina", not en_texto and Input.is_physical_key_pressed(KEY_T))

func _on_visibility_changed() -> void:
	if visible:
		_desactivar_ui_pie()
		_sincronizar_estado_motor()
		_sincronizar_estado_luces()
		_actualizar_color_botones()
		_actualizar_testigos_tablero()
		var sm := get_node_or_null("/root/SettingsManager")
		if sm:
			aplicar_modo_pc(bool(sm.get("modo_pc")))
	else:
		if not Engine.get_meta("dron_camara_activa", false):
			_reactivar_ui_pie()
		_apagar_bocina()
		if boton_freno_mano and boton_freno_mano.button_pressed:
			boton_freno_mano.button_pressed = false
			_freno_mano_activo = false
			_on_freno_mano_up()
		if panel_opacidad_hud and panel_opacidad_hud.visible:
			panel_opacidad_hud.visible = false
		if is_instance_valid(_barra_teclas_pc):
			_barra_teclas_pc.visible = false

func _on_boton_motor_pressed() -> void:
	var iv = _get_iv()
	if is_instance_valid(iv):
		var nuevo_estado: bool = not bool(iv.get("motor_encendido"))
		iv.set("motor_encendido", nuevo_estado)
		if is_instance_valid(vehiculo) and "motor_encendido_vehiculo" in vehiculo:
			vehiculo.set("motor_encendido_vehiculo", nuevo_estado)
		if nuevo_estado and iv.get("freno_mano") == true and iv.has_method("set_fmano"):
			iv.call("set_fmano", false)
	_sincronizar_estado_motor()

func _on_freno_motor_toggled(activo: bool) -> void:
	var iv = _get_iv()
	if is_instance_valid(iv) and "freno_motor" in iv:
		iv.freno_motor = activo

func _cambiar_marcha_directa(m: String) -> void:
	var iv = _get_iv()
	if is_instance_valid(iv):
		match m:
			"D":
				if iv.has_method("set_marcha_enum"):
					iv.call("set_marcha_enum", 3)
				if iv.has_method("set_fmano"):
					iv.call("set_fmano", false)
			"N":
				if iv.has_method("set_marcha_enum"):
					iv.call("set_marcha_enum", 2)
			"R":
				if iv.has_method("set_marcha_enum"):
					iv.call("set_marcha_enum", 1)
				if iv.has_method("set_fmano"):
					iv.call("set_fmano", false)

func _desactivar_ui_pie() -> void:
	var root = get_tree().get_root() if get_tree() else null
	if not root: return
	for pattern in ["*UIpie*", "*UiPie*", "*uipie*", "*UIPie*", "*Uipie*"]:
		var ui_pies = root.find_children(pattern, "", true, false)
		for pie in ui_pies:
			if is_instance_valid(pie) and (pie is CanvasLayer or pie is Control):
				pie.visible = false
				pie.process_mode = Node.PROCESS_MODE_DISABLED
				var controles = pie.get_node_or_null("Controles")
				if controles:
					controles.visible = false

func _reactivar_ui_pie() -> void:
	var root = get_tree().get_root() if get_tree() else null
	if not root: return
	for pattern in ["*UIpie*", "*UiPie*", "*uipie*", "*UIPie*", "*Uipie*"]:
		var ui_pies = root.find_children(pattern, "", true, false)
		for pie in ui_pies:
			if is_instance_valid(pie) and (pie is CanvasLayer or pie is Control):
				pie.process_mode = Node.PROCESS_MODE_INHERIT
				pie.visible = true
				var controles = pie.get_node_or_null("Controles")
				if controles:
					controles.visible = true

func _apagar_bocina() -> void:
	if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
		_bocina_ref.set_bocina(false)

# ════════════════════════════════════════════════════════════════════
#  APLICAR SHADER BOTONES
# ════════════════════════════════════════════════════════════════════

func _aplicar_shader_botones() -> void:
	# El botón de motor se maneja con MotorSwitch.gd (visual+toggle propio).
	if boton_freno_mano:
		boton_freno_mano.self_modulate = Color.WHITE

# ════════════════════════════════════════════════════════════════════
#  ACTUALIZACIÓN DE UI
# ════════════════════════════════════════════════════════════════════

func _process(_delta: float) -> void:
	_sincronizar_estado_motor()

	if not visible or not vehiculo:
		return

	# Mostrar Marcha Actual (ej: N, R, D1..D10)
	if label_marcha:
		label_marcha.text = _get_texto_marcha()
	_procesar_control_crucero(_delta)
	_actualizar_testigos_tablero()
	# Actualizar color del botón de motor
	_actualizar_color_botones()
	_actualizar_animacion_direccionales()
	# Velocímetro
	_actualizar_velocimetro()
	# RPM
	_actualizar_rpm()
	# Combustible
	_actualizar_combustible()
	# GPS HUD
	_actualizar_gps_hud(_delta)
	# Estado visual de teclas/iconos en Modo PC
	if _es_modo_pc():
		_actualizar_estado_hud_pc()

func _configurar_gps_hud_inicial() -> void:
	if _gps_camera:
		# OPTIMIZACIÓN MÁXIMA DE FPS: Renderizar ÚNICAMENTE la capa 2 (carreteras planas sin sombreado).
		# Ignora 100% de los modelos 3D pesados, vegetación, vehículos, sombras y luces del mundo principal.
		_gps_camera.cull_mask = 2
		_gps_camera.far = 500.0
		_gps_camera.near = 1.0
		_gps_camera.fov = 50.0
		
		# Environment ultra ligero sin sombras ni post-procesado
		var map_env = Environment.new()
		map_env.background_mode = Environment.BG_COLOR
		map_env.background_color = Color(0.07, 0.08, 0.11, 1.0)
		map_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		map_env.ambient_light_color = Color(0.85, 0.90, 0.95)
		map_env.background_color = Color(0.045, 0.058, 0.082, 1.0)
		map_env.ambient_light_energy = 1.45
		_gps_camera.environment = map_env

	if _gps_viewport:
		_gps_viewport.msaa_3d = Viewport.MSAA_DISABLED
	if _panel_gps:
		_panel_gps.mouse_filter = Control.MOUSE_FILTER_STOP
		_panel_gps.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_estilizar_minimap_cockpit()
		for ch in _panel_gps.get_children():
			if ch is Control:
				(ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not _panel_gps.gui_input.is_connected(_on_panel_gps_gui_input):
			_panel_gps.gui_input.connect(_on_panel_gps_gui_input)
	call_deferred("_asegurar_carreteras_en_capa_gps")

var _lbl_brujula_gps: Label = null
var _lbl_hint_gps: Label = null
var _ultimo_deg_gps: int = -1

func _estilizar_minimap_cockpit() -> void:
	if not is_instance_valid(_panel_gps):
		return
	var fuente_gps := load("res://recursos/fonts/Moderniz.otf") as Font if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	# Marco Automotive Glassmorphism para el minimapa
	var sb_gps := StyleBoxFlat.new()
	sb_gps.bg_color = Color(0.05, 0.06, 0.08, 0.92)
	sb_gps.border_color = Color(0.78, 0.81, 0.85, 0.28)
	sb_gps.set_border_width_all(1)
	sb_gps.border_width_top = 2
	sb_gps.set_corner_radius_all(12)
	sb_gps.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb_gps.shadow_size = 8
	sb_gps.shadow_offset = Vector2(0, 3)
	_panel_gps.add_theme_stylebox_override("panel", sb_gps)

	# Ocultar etiqueta vieja "NAVEGACIÓN" si existe para reemplazarla por barra cockpit limpia
	for ch in _panel_gps.find_children("*", "Label", true, false):
		var lb := ch as Label
		if lb and lb != _icono_veh_gps and lb.name != "LblDestinoGPS" and ("NAVEG" in lb.text.to_upper()):
			lb.visible = false

	var hud_capa := _panel_gps.get_node_or_null("MinimapCockpitHUD") as Control
	if is_instance_valid(hud_capa):
		return
	hud_capa = Control.new()
	hud_capa.name = "MinimapCockpitHUD"
	hud_capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Pill superior izquierda: indicador GPS en vivo
	var pill_nav := PanelContainer.new()
	pill_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_nav.anchor_left = 0.0
	pill_nav.anchor_top = 0.0
	pill_nav.offset_left = 8.0
	pill_nav.offset_top = 8.0
	var sb_pill := StyleBoxFlat.new()
	sb_pill.bg_color = Color(0.05, 0.06, 0.08, 0.84)
	sb_pill.border_color = Color(0.88, 0.68, 0.28, 0.45)
	sb_pill.set_border_width_all(1)
	sb_pill.set_corner_radius_all(6)
	sb_pill.content_margin_left = 8.0
	sb_pill.content_margin_right = 8.0
	sb_pill.content_margin_top = 3.0
	sb_pill.content_margin_bottom = 3.0
	pill_nav.add_theme_stylebox_override("panel", sb_pill)
	var lbl_nav := Label.new()
	lbl_nav.text = "● GPS NAV"
	lbl_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fuente_gps:
		lbl_nav.add_theme_font_override("font", fuente_gps)
	lbl_nav.add_theme_font_size_override("font_size", 10)
	lbl_nav.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.96))
	pill_nav.add_child(lbl_nav)
	hud_capa.add_child(pill_nav)

	# Pill superior derecha: brújula y rumbo dinámico
	var pill_comp := PanelContainer.new()
	pill_comp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_comp.anchor_left = 1.0
	pill_comp.anchor_right = 1.0
	pill_comp.anchor_top = 0.0
	pill_comp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pill_comp.offset_right = -8.0
	pill_comp.offset_top = 8.0
	var sb_comp := sb_pill.duplicate() as StyleBoxFlat
	sb_comp.border_color = Color(0.78, 0.81, 0.85, 0.28)
	pill_comp.add_theme_stylebox_override("panel", sb_comp)
	_lbl_brujula_gps = Label.new()
	_lbl_brujula_gps.text = "N · 000°"
	_lbl_brujula_gps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fuente_gps:
		_lbl_brujula_gps.add_theme_font_override("font", fuente_gps)
	_lbl_brujula_gps.add_theme_font_size_override("font_size", 10)
	_lbl_brujula_gps.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.95))
	pill_comp.add_child(_lbl_brujula_gps)
	hud_capa.add_child(pill_comp)

	# Hint discreto inferior derecha para abrir mapa grande
	var pill_hint := PanelContainer.new()
	pill_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_hint.anchor_left = 1.0
	pill_hint.anchor_right = 1.0
	pill_hint.anchor_top = 1.0
	pill_hint.anchor_bottom = 1.0
	pill_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pill_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pill_hint.offset_right = -8.0
	pill_hint.offset_bottom = -8.0
	var sb_hint := sb_comp.duplicate() as StyleBoxFlat
	sb_hint.bg_color = Color(0.05, 0.06, 0.08, 0.78)
	pill_hint.add_theme_stylebox_override("panel", sb_hint)
	_lbl_hint_gps = Label.new()
	_lbl_hint_gps.text = "M · MAPA" if _es_modo_pc() else "AMPLIAR"
	_lbl_hint_gps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if fuente_gps:
		_lbl_hint_gps.add_theme_font_override("font", fuente_gps)
	_lbl_hint_gps.add_theme_font_size_override("font_size", 9)
	_lbl_hint_gps.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86, 0.86))
	pill_hint.add_child(_lbl_hint_gps)
	hud_capa.add_child(pill_hint)

	_panel_gps.add_child(hud_capa)

func _asegurar_carreteras_en_capa_gps() -> void:
	if not get_tree() or not get_tree().current_scene:
		return
	var escena := get_tree().current_scene
	for n in escena.find_children("*", "RoadSegment", true, false):
		for m in n.find_children("*", "MeshInstance3D", true, false):
			if m is MeshInstance3D:
				(m as MeshInstance3D).layers |= 2
	for rc in escena.find_children("*", "RoadContainer", true, false):
		for m in rc.find_children("*", "MeshInstance3D", true, false):
			if m is MeshInstance3D:
				(m as MeshInstance3D).layers |= 2
	var ctrl_carr := escena.find_child("ControladorCarreteras", true, false)
	if is_instance_valid(ctrl_carr):
		for m in ctrl_carr.find_children("*", "MeshInstance3D", true, false):
			if m is MeshInstance3D:
				(m as MeshInstance3D).layers |= 2

	if _panel_gps:
		var overlay = _panel_gps.get_node_or_null("Overlay")
		if overlay and not _linea_gps_hud:
			_linea_gps_hud_borde = Line2D.new()
			_linea_gps_hud_borde.name = "LineaRutaHUDBorde"
			_linea_gps_hud_borde.width = 12.0
			_linea_gps_hud_borde.default_color = Color(0.05, 0.08, 0.14, 0.88)
			_linea_gps_hud_borde.joint_mode = Line2D.LINE_JOINT_ROUND
			_linea_gps_hud_borde.begin_cap_mode = Line2D.LINE_CAP_ROUND
			_linea_gps_hud_borde.end_cap_mode = Line2D.LINE_CAP_ROUND
			_linea_gps_hud_borde.antialiased = true
			overlay.add_child(_linea_gps_hud_borde)
			overlay.move_child(_linea_gps_hud_borde, 0)

			_linea_gps_hud = Line2D.new()
			_linea_gps_hud.name = "LineaRutaHUD"
			_linea_gps_hud.width = 7.0
			_linea_gps_hud.default_color = Color(0.95, 0.74, 0.30, 0.98)
			_linea_gps_hud.joint_mode = Line2D.LINE_JOINT_ROUND
			_linea_gps_hud.begin_cap_mode = Line2D.LINE_CAP_ROUND
			_linea_gps_hud.end_cap_mode = Line2D.LINE_CAP_ROUND
			_linea_gps_hud.antialiased = true
			overlay.add_child(_linea_gps_hud)
			overlay.move_child(_linea_gps_hud, 1)

func _actualizar_gps_hud(delta: float) -> void:
	if not _gps_camera or not vehiculo or not is_instance_valid(vehiculo):
		return
		
	# Vincular el SubViewport del CanvasLayer al World3D de la escena principal
	if _gps_viewport and not _gps_viewport.world_3d and vehiculo.get_world_3d():
		_gps_viewport.world_3d = vehiculo.get_world_3d()
	_gps_road_scan_timer += delta
	if _gps_road_scan_timer >= 2.0:
		_gps_road_scan_timer = 0.0
		_asegurar_carreteras_en_capa_gps()
		
	# Sincronización con CelularUI (Ruta Waze)
	if not is_instance_valid(_cel_ui_ref):
		_cel_ui_ref = get_node_or_null("/root/CelularUI")
		if not _cel_ui_ref and get_tree() and get_tree().current_scene:
			_cel_ui_ref = get_tree().current_scene.find_child("CelularUI", true, false)

	var fwd_v: Vector3 = -vehiculo.global_transform.basis.z
	fwd_v.y = 0.0
	var target_yaw: float = atan2(-fwd_v.x, -fwd_v.z) if fwd_v.length_squared() > 0.001 else vehiculo.global_rotation.y
	if not _gps_hud_yaw_init:
		_gps_hud_yaw = target_yaw
		_gps_hud_yaw_init = true
	else:
		var diff_yaw: float = wrapf(target_yaw - _gps_hud_yaw, -PI, PI)
		if absf(diff_yaw) > deg_to_rad(10.0):
			_gps_hud_yaw = wrapf(_gps_hud_yaw + diff_yaw * clampf(delta * 2.2, 0.0, 1.0), -PI, PI)

	var look_ahead := Vector3(-sin(_gps_hud_yaw), 0.0, -cos(_gps_hud_yaw)) * 10.0
	var pos_target = vehiculo.global_position + look_ahead + Vector3(0.0, 75.0, 0.0)
	_gps_camera.global_position = _gps_camera.global_position.lerp(pos_target, clampf(delta * 12.0, 0.0, 1.0))
	_gps_camera.rotation = Vector3(-PI / 2.0, _gps_hud_yaw, 0.0)
	
	if _icono_veh_gps:
		_icono_veh_gps.rotation = wrapf(_gps_hud_yaw - target_yaw, -PI, PI)

	if is_instance_valid(_lbl_brujula_gps):
		var deg: int = int(round(fposmod(-rad_to_deg(target_yaw), 360.0))) % 360
		if deg != _ultimo_deg_gps:
			_ultimo_deg_gps = deg
			var dirs: Array[String] = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]
			var idx_d: int = int(round(float(deg) / 45.0)) % 8
			_lbl_brujula_gps.text = "%s · %03d°" % [dirs[idx_d], deg]
	if is_instance_valid(_lbl_hint_gps):
		_lbl_hint_gps.text = "M · MAPA" if _es_modo_pc() else "AMPLIAR"

	_actualizar_linea_ruta_hud(_cel_ui_ref)

func _actualizar_linea_ruta_hud(cel_ui: Node) -> void:
	if not _linea_gps_hud or not _gps_camera:
		return
		
	var path_3d: PackedVector3Array = []
	if cel_ui and is_instance_valid(cel_ui):
		var route_val = cel_ui.get("waze_route")
		if route_val and route_val is PackedVector3Array:
			path_3d = route_val
			
	if path_3d.is_empty():
		var gps_line_node = vehiculo.find_child("GPSRutaLinea", true, false)
		if not gps_line_node and get_tree() and get_tree().current_scene:
			gps_line_node = get_tree().current_scene.find_child("GPSRutaLinea", true, false)
		if gps_line_node and gps_line_node.get("active") == true:
			var lp = gps_line_node.get("last_path")
			if lp and lp is PackedVector3Array:
				path_3d = lp

	if path_3d.is_empty() and get_tree() and get_tree().root.has_meta("destino_gps_mapa"):
		var dest_meta = get_tree().root.get_meta("destino_gps_mapa")
		if dest_meta is Dictionary and dest_meta.has("pos") and is_instance_valid(vehiculo):
			var p_dest: Vector3 = dest_meta["pos"]
			path_3d = PackedVector3Array([vehiculo.global_position + Vector3(0, 1.0, 0), p_dest + Vector3(0, 1.0, 0)])
			_actualizar_etiqueta_destino_gps(dest_meta, vehiculo.global_position.distance_to(p_dest))
	elif _panel_gps:
		var lbl_dest := _panel_gps.get_node_or_null("LblDestinoGPS") as Label
		if lbl_dest:
			lbl_dest.visible = false

	if path_3d.size() < 2:
		_linea_gps_hud.clear_points()
		if is_instance_valid(_linea_gps_hud_borde):
			_linea_gps_hud_borde.clear_points()
		return

	var points_2d: Array[Vector2] = []
	for i in range(path_3d.size()):
		var p_a: Vector3 = path_3d[i]
		if i < path_3d.size() - 1:
			var p_b: Vector3 = path_3d[i + 1]
			var pasos := maxi(1, int(ceil(p_a.distance_to(p_b) / 8.0)))
			for s in range(pasos):
				var pt := p_a.lerp(p_b, float(s) / float(pasos))
				if not _gps_camera.is_position_behind(pt):
					points_2d.append(_gps_camera.unproject_position(pt))
		else:
			if not _gps_camera.is_position_behind(p_a):
				points_2d.append(_gps_camera.unproject_position(p_a))
			
	var packed_pts := PackedVector2Array(points_2d)
	_linea_gps_hud.points = packed_pts
	if is_instance_valid(_linea_gps_hud_borde):
		_linea_gps_hud_borde.points = packed_pts


func _actualizar_etiqueta_destino_gps(dest_meta: Dictionary, dist_m: float) -> void:
	if not _panel_gps:
		return
	var lbl := _panel_gps.get_node_or_null("LblDestinoGPS") as Label
	if not lbl:
		lbl = Label.new()
		lbl.name = "LblDestinoGPS"
		lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lbl.offset_top = -26.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.32, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		lbl.add_theme_constant_override("outline_size", 4)
		_panel_gps.add_child(lbl)
	lbl.visible = true
	var dist_txt := ("%.1f km" % (dist_m / 1000.0)) if dist_m >= 1000.0 else ("%d m" % int(round(dist_m)))
	lbl.text = "🏁 %s · %s" % [str(dest_meta.get("nombre", "Descarga")), dist_txt]

func _actualizar_velocimetro() -> void:
	var vel_kmh: float = vehiculo.linear_velocity.length() * 3.6
	var vel_norm: float = clamp(vel_kmh / velocidad_maxima, 0.0, 1.0)
	if _velo_rect:
		var mat := _velo_rect.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("velocidad", vel_norm)
	if _label_vel:
		_label_vel.text = str(int(vel_kmh))

func _actualizar_rpm() -> void:
	if not _motor_ref:
		return
	var rpm_val: float = 0.0
	var rpm_src: Node = null

	# Buscar ControladorRPM bajo el nodo Motor
	if _motor_ref.has_node("ControladorRPM"):
		rpm_src = _motor_ref.get_node_or_null("ControladorRPM")
	else:
		rpm_src = _motor_ref.find_child("ControladorRPM", true, false)

	# Leer rpm_maximas desde la config del motor PRIMERO (fuente más fiable)
	var rpm_max: float = rpm_maxima  # fallback al export
	var cfg = null
	if _motor_ref.has_method("get"):
		cfg = _motor_ref.get("config")
	if cfg != null:
		var v = cfg.get("rpm_maximas") if cfg.has_method("get") else null
		if v != null:
			rpm_max = max(float(v), 1.0)
	elif rpm_src != null and rpm_src.has_method("get"):
		# Intentar leer desde el config del controlador_rpm
		var src_cfg = rpm_src.get("config")
		if src_cfg != null:
			var v = src_cfg.get("rpm_maximas") if src_cfg.has_method("get") else null
			if v != null:
				rpm_max = max(float(v), 1.0)

	# Leer valor actual de RPM
	if rpm_src != null and rpm_src.has_method("get"):
		var tmp = rpm_src.get("rpm_actual")
		if tmp != null:
			rpm_val = float(tmp)
		elif rpm_src.has_method("get_rpm_norm"):
			rpm_val = float(rpm_src.call("get_rpm_norm")) * rpm_max
	else:
		# Fallback directo a motor.rpm_motor
		var tmp2 = _motor_ref.get("rpm_motor") if _motor_ref.has_method("get") else null
		if tmp2 != null:
			rpm_val = float(tmp2)

	# Normalizar — siempre clamp para que el shader nunca reciba >1.0 (causa loop visual)
	var rpm_n: float = clamp(rpm_val / max(rpm_max, 1.0), 0.0, 1.0)

	if _velo_rect:
		var mat := _velo_rect.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("rpm_norm", rpm_n)
	if _bar_rpm:
		_bar_rpm.value = rpm_n * 100.0
	if _label_rpm:
		_label_rpm.text = str(int(rpm_val))
		if rpm_n > 0.85:
			_label_rpm.modulate = Color(0.88, 0.42, 0.35, 1.0)
		else:
			_label_rpm.modulate = Color(0.82, 0.85, 0.88, 0.95)

func _actualizar_combustible() -> void:
	# Usa nivel_combustible_l / capacidad_combustible_l si el motor lo expone.
	var nivel: float = 1.0
	if _motor_ref:
		var lts: Variant  = _motor_ref.get("nivel_combustible_l")
		var cap: Variant  = _motor_ref.get("capacidad_combustible_l")
		if lts != null and cap != null and float(cap) > 0.0:
			nivel = clamp(float(lts) / float(cap), 0.0, 1.0)
		elif _motor_ref.get("combustible") != null:
			nivel = clamp(float(_motor_ref.get("combustible")), 0.0, 1.0)
	elif vehiculo.get("combustible") != null:
		nivel = clamp(float(vehiculo.get("combustible")), 0.0, 1.0)
	if _comb_rect:
		var mat := _comb_rect.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("combustible", nivel)
	if _bar_gas:
		_bar_gas.value = nivel * 100.0
	if _label_gas:
		_label_gas.text = str(int(nivel * 100.0)) + "%"
		if nivel < 0.20:
			_label_gas.modulate = Color(0.88, 0.55, 0.30, 1.0)
		else:
			_label_gas.modulate = Color(0.82, 0.85, 0.88, 0.95)

# ════════════════════════════════════════════════════════════════════
#  EVENTOS DE BOTONES
# ════════════════════════════════════════════════════════════════════

func _on_cambiar_camara() -> void:
	var ahora_ms: int = Time.get_ticks_msec()
	if ahora_ms - _ultimo_cambio_camara_ms < COOLDOWN_CAMARA_MS:
		return
	_ultimo_cambio_camara_ms = ahora_ms
	# Preferir delegar a la referencia `camera_manager` del vehículo (propiedad/script),
	# si no existe, intentar buscar un nodo hijo llamado 'CameraManager'.
	if vehiculo:
		var cm: Node = null
		var maybe_cm = null
		if vehiculo.has_method("get"):
			maybe_cm = vehiculo.get("camera_manager")
			# También admitir nombre alternativo en camelcase
			if maybe_cm == null:
				maybe_cm = vehiculo.get("CameraManager") if vehiculo.has_method("get") else null
			if maybe_cm != null:
				cm = maybe_cm
			else:
				cm = vehiculo.get_node_or_null("CameraManager")

		if cm:
			if cm.has_method("alternar_camara"):
				cm.alternar_camara()
				return
			# Compatibilidad amplia: activar/seleccionar/mover
			if cm.has_method("activar_camara"):
				cm.activar_camara(0)
				return

	# Fallback a GameManager global (soporta GDScript o C#)
	var gm = get_node_or_null("/root/GameManager")
	if gm:
		if gm.has_method("CambiarCamaraGlobal"):
			gm.call("CambiarCamaraGlobal", 0)
		elif gm.has_method("cambiar_camara_global"):
			gm.call("cambiar_camara_global")
		else:
			push_warning("UIVehiculo: GameManager no expone método para cambiar cámara.")

func _on_boton_motor_toggle(_activo: bool) -> void:
	# Handler obsoleto: ya no fuerza el motor; el toggle real es BtnCorriente.
	pass

func _on_boton_camara_input(event: InputEvent) -> void:
	if not _es_presion_primaria(event):
		return
	_on_cambiar_camara()
	get_viewport().set_input_as_handled()

func _on_boton_salir_input(event: InputEvent) -> void:
	if not _es_presion_primaria(event):
		return
	_on_boton_salir()
	get_viewport().set_input_as_handled()

func _on_boton_freno_mano_toggled(activo: bool) -> void:
	_freno_mano_activo = activo
	if is_instance_valid(_get_iv()):
		_get_iv().freno_mano = _freno_mano_activo

func _on_boton_freno_mano_input(event: InputEvent) -> void:
	if _es_inicio_presion(event):
		if is_instance_valid(_get_iv()):
			_freno_mano_activo = not _get_iv().freno_mano
			_get_iv().freno_mano = _freno_mano_activo
		else:
			_freno_mano_activo = not _freno_mano_activo
		get_viewport().set_input_as_handled()

func _on_freno_mano_down() -> void:
	if not is_instance_valid(_get_iv()):
		return
	_get_iv().freno_mano = true

func _on_freno_mano_up() -> void:
	if not is_instance_valid(_get_iv()):
		return
	_get_iv().freno_mano = false

func _on_boton_baul_input(event: InputEvent) -> void:
	if not _es_presion_primaria(event):
		return
	_toggle_baul()
	get_viewport().set_input_as_handled()

func _toggle_baul() -> void:
	if _anim_player_baul == null:
		push_warning("UIVehiculo: no se encontró AnimationPlayer para controlar el baúl.")
		return

	if _anim_player_baul.is_playing() and _anim_player_baul.current_animation == "abrir_baul":
		return

	if not _baul_abierto:
		_baul_abierto = true
		_anim_player_baul.play("abrir_baul")
		if _anim_player_baul.has_animation("motor_encendido"):
			_anim_player_baul.queue("motor_encendido")
	else:
		_baul_abierto = false
		_detener_motor_baul()
		_anim_player_baul.play_backwards("abrir_baul")

func _detener_motor_baul() -> void:
	if _anim_player_baul:
		if _anim_player_baul.current_animation == "motor_encendido":
			_anim_player_baul.stop(true)

	if _audio_motor_baul and _audio_motor_baul.playing:
		_audio_motor_baul.stop()

func _on_boton_salir() -> void:
	print("UIVehiculo: BotonSalir presionado. Vehiculo=", vehiculo)
	var jugador = null
	if vehiculo and vehiculo.has_method("get"):
		jugador = vehiculo.get("jugador_ref")

	if vehiculo and vehiculo.has_method("bajar_jugador"):
		vehiculo.bajar_jugador()
	elif jugador and jugador.has_method("salir_del_vehiculo"):
		jugador.salir_del_vehiculo()
	elif is_instance_valid(jugador):
		if _get_gv() and _get_gv().has_method("bajar_jugador_de_vehiculo"): _get_gv().bajar_jugador_de_vehiculo(jugador, vehiculo)

	visible = false

	# Asegurar que, después de un frame (para que el vehículo termine su lógica),
	# la cámara se restaure al jugador si existe una Camera3D bajo su nodo.
	await get_tree().process_frame
	if jugador and is_instance_valid(jugador):
		var cam = jugador.find_child("Camera3D", true, false)
		if cam and cam is Camera3D:
			cam.make_current()
			print("UIVehiculo: Cámara restaurada al jugador ->", cam.get_path())
	# Lanzar verificación post-salida que fuerce restauración de estado del jugador
	call_deferred("_asegurar_salida_post", jugador, vehiculo)

func _on_centrar_volante() -> void:
	# If there's a physical/screen steering control, let it perform a smooth centering
	# and update InputVehiculo itself via its setter. Avoid forcing InputVehiculo
	# immediately to prevent conflicting, abrupt changes.
	if volante_control and volante_control.has_method("centrar_volante"):
		volante_control.centrar_volante()
		return

	# Fallback: if no volante control exists, center input directly.
	if is_instance_valid(_get_iv()):
		_get_iv().centrar_direccion()

func _on_direccional_izquierda() -> void:
	_ensure_direccionales()
	if _direccionales and is_instance_valid(_direccionales):
		if _direccionales.has_method("toggle_izquierda"):
			_direccionales.call("toggle_izquierda")
		elif _direccionales.has_method("toggle_direccional_izquierda"):
			_direccionales.call("toggle_direccional_izquierda")
		elif _direccionales.has_method("activar_izquierda"):
			if _direccionales.get("parpadeando_izquierda"):
				_direccionales.call("desactivar_izquierda")
			else:
				_direccionales.call("activar_izquierda")
		if "parpadeando_izquierda" in _direccionales:
			_dir_izq_activa = bool(_direccionales.get("parpadeando_izquierda"))
			_dir_der_activa = bool(_direccionales.get("parpadeando_derecha")) if "parpadeando_derecha" in _direccionales else false
		elif "_parpadeando_izq" in _direccionales:
			_dir_izq_activa = bool(_direccionales.get("_parpadeando_izq"))
			_dir_der_activa = bool(_direccionales.get("_parpadeando_der")) if "_parpadeando_der" in _direccionales else false
		else:
			_dir_izq_activa = not _dir_izq_activa
			if _dir_izq_activa:
				_dir_der_activa = false
	else:
		_dir_izq_activa = not _dir_izq_activa
		if _dir_izq_activa:
			_dir_der_activa = false
	_emergencia_activa = false
	if boton_emergencia:
		boton_emergencia.set_pressed_no_signal(false)
	if vehiculo:
		if "direccional_izquierda" in vehiculo:
			vehiculo.set("direccional_izquierda", _dir_izq_activa)
		if "direccional_derecha" in vehiculo:
			vehiculo.set("direccional_derecha", _dir_der_activa)
		if "luces_emergencia" in vehiculo:
			vehiculo.set("luces_emergencia", false)
	if is_instance_valid(_get_iv()):
		if _get_iv().has_method("set_direccional"):
			_get_iv().set_direccional("izquierda")
	_animar_toque_direccional(boton_dir_izq, -1)

func _on_direccional_derecha() -> void:
	_ensure_direccionales()
	if _direccionales and is_instance_valid(_direccionales):
		if _direccionales.has_method("toggle_derecha"):
			_direccionales.call("toggle_derecha")
		elif _direccionales.has_method("activar_derecha"):
			if _direccionales.get("parpadeando_derecha"):
				_direccionales.call("desactivar_derecha")
			else:
				_direccionales.call("activar_derecha")
		if "parpadeando_derecha" in _direccionales:
			_dir_der_activa = bool(_direccionales.get("parpadeando_derecha"))
			_dir_izq_activa = bool(_direccionales.get("parpadeando_izquierda")) if "parpadeando_izquierda" in _direccionales else false
		elif "_parpadeando_der" in _direccionales:
			_dir_der_activa = bool(_direccionales.get("_parpadeando_der"))
			_dir_izq_activa = bool(_direccionales.get("_parpadeando_izq")) if "_parpadeando_izq" in _direccionales else false
		else:
			_dir_der_activa = not _dir_der_activa
			if _dir_der_activa:
				_dir_izq_activa = false
	else:
		_dir_der_activa = not _dir_der_activa
		if _dir_der_activa:
			_dir_izq_activa = false
	_emergencia_activa = false
	if boton_emergencia:
		boton_emergencia.set_pressed_no_signal(false)
	if vehiculo:
		if "direccional_izquierda" in vehiculo:
			vehiculo.set("direccional_izquierda", _dir_izq_activa)
		if "direccional_derecha" in vehiculo:
			vehiculo.set("direccional_derecha", _dir_der_activa)
		if "luces_emergencia" in vehiculo:
			vehiculo.set("luces_emergencia", false)
	if is_instance_valid(_get_iv()):
		if _get_iv().has_method("set_direccional"):
			_get_iv().set_direccional("derecha")
	_animar_toque_direccional(boton_dir_der, 1)

func _animar_toque_direccional(btn: Button, dir_sign: int) -> void:
	if not btn or not is_instance_valid(btn):
		return
	btn.pivot_offset = btn.size * 0.5
	var tw: Tween = null
	if btn == boton_dir_izq:
		if _tween_dir_izq and _tween_dir_izq.is_valid():
			_tween_dir_izq.kill()
		tw = create_tween().set_parallel(true)
		_tween_dir_izq = tw
	elif btn == boton_dir_der:
		if _tween_dir_der and _tween_dir_der.is_valid():
			_tween_dir_der.kill()
		tw = create_tween().set_parallel(true)
		_tween_dir_der = tw
	else:
		if _tween_emergencia and _tween_emergencia.is_valid():
			_tween_emergencia.kill()
		tw = create_tween().set_parallel(true)
		_tween_emergencia = tw
	btn.scale = Vector2(0.86, 0.86)
	btn.rotation = 0.0
	var ang := float(dir_sign) * 0.11
	tw.tween_property(btn, "scale", Vector2(1.22, 1.22), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(btn, "rotation", ang, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var tw2 := tw.chain()
	tw2.set_parallel(true)
	tw2.tween_property(btn, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_property(btn, "rotation", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _actualizar_animacion_direccionales() -> void:
	var fase_izq := false
	var fase_der := false
	if _direccionales and is_instance_valid(_direccionales):
		if "parpadeando_izquierda" in _direccionales:
			_dir_izq_activa = bool(_direccionales.get("parpadeando_izquierda"))
		elif "_parpadeando_izq" in _direccionales:
			_dir_izq_activa = bool(_direccionales.get("_parpadeando_izq"))
		if "parpadeando_derecha" in _direccionales:
			_dir_der_activa = bool(_direccionales.get("parpadeando_derecha"))
		elif "_parpadeando_der" in _direccionales:
			_dir_der_activa = bool(_direccionales.get("_parpadeando_der"))
		if "_estacionarias_activas" in _direccionales:
			_emergencia_activa = bool(_direccionales.get("_estacionarias_activas"))
		else:
			_emergencia_activa = _dir_izq_activa and _dir_der_activa
		if "estado_izquierda" in _direccionales:
			fase_izq = bool(_direccionales.get("estado_izquierda"))
		elif "_energia_dir_izq" in _direccionales:
			fase_izq = float(_direccionales.get("_energia_dir_izq")) > 0.01
		else:
			fase_izq = _dir_izq_activa
		if "estado_derecha" in _direccionales:
			fase_der = bool(_direccionales.get("estado_derecha"))
		elif "_energia_dir_der" in _direccionales:
			fase_der = float(_direccionales.get("_energia_dir_der")) > 0.01
		else:
			fase_der = _dir_der_activa
	else:
		var fallback_on := fmod(float(Time.get_ticks_msec()) * 0.001, 1.0) < 0.5
		fase_izq = (_dir_izq_activa or _emergencia_activa) and fallback_on
		fase_der = (_dir_der_activa or _emergencia_activa) and fallback_on

	var izq_on := _dir_izq_activa or _emergencia_activa
	var der_on := _dir_der_activa or _emergencia_activa
	var pulso_izq := 1.0 if (izq_on and fase_izq) else 0.0
	var pulso_der := 1.0 if (der_on and fase_der) else 0.0
	var pulso_emer := 1.0 if (_emergencia_activa and (fase_izq or fase_der)) else 0.0

	if boton_dir_izq and is_instance_valid(boton_dir_izq):
		boton_dir_izq.pivot_offset = boton_dir_izq.size * 0.5
		if boton_dir_izq.toggle_mode:
			boton_dir_izq.set_pressed_no_signal(izq_on)
		boton_dir_izq.modulate = Color(0.60, 0.62, 0.66, 0.90).lerp(Color(1.80, 1.25, 0.35, 1.0), pulso_izq) if izq_on else Color.WHITE
		if not (_tween_dir_izq and _tween_dir_izq.is_valid()):
			var s_i := lerpf(1.0, 1.14, pulso_izq) if izq_on else 1.0
			boton_dir_izq.scale = Vector2(s_i, s_i)
	if boton_dir_der and is_instance_valid(boton_dir_der):
		boton_dir_der.pivot_offset = boton_dir_der.size * 0.5
		if boton_dir_der.toggle_mode:
			boton_dir_der.set_pressed_no_signal(der_on)
		boton_dir_der.modulate = Color(0.60, 0.62, 0.66, 0.90).lerp(Color(1.80, 1.25, 0.35, 1.0), pulso_der) if der_on else Color.WHITE
		if not (_tween_dir_der and _tween_dir_der.is_valid()):
			var s_d := lerpf(1.0, 1.14, pulso_der) if der_on else 1.0
			boton_dir_der.scale = Vector2(s_d, s_d)
	if boton_emergencia and is_instance_valid(boton_emergencia):
		boton_emergencia.pivot_offset = boton_emergencia.size * 0.5
		if boton_emergencia.toggle_mode:
			boton_emergencia.set_pressed_no_signal(_emergencia_activa)
		boton_emergencia.modulate = Color(0.60, 0.62, 0.66, 0.90).lerp(Color(1.80, 0.42, 0.35, 1.0), pulso_emer) if _emergencia_activa else Color.WHITE
		if not (_tween_emergencia and _tween_emergencia.is_valid()):
			var s_e := lerpf(1.0, 1.14, pulso_emer) if _emergencia_activa else 1.0
			boton_emergencia.scale = Vector2(s_e, s_e)

func _on_bocina_down() -> void:
	_ensure_bocina()
	if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
		_bocina_ref.set_bocina(true)

func _on_bocina_up() -> void:
	_ensure_bocina()
	if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
		_bocina_ref.set_bocina(false)

func _on_bocina_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_ensure_bocina()
		if event.pressed:
			if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
				_bocina_ref.set_bocina(true)
		else:
			if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
				_bocina_ref.set_bocina(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if _usar_solo_screen_touch(event):
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_ensure_bocina()
			if event.pressed:
				if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
					_bocina_ref.set_bocina(true)
			else:
				if _bocina_ref and is_instance_valid(_bocina_ref) and _bocina_ref.has_method("set_bocina"):
					_bocina_ref.set_bocina(false)
			get_viewport().set_input_as_handled()

func _ensure_bocina() -> void:
	if _bocina_ref and is_instance_valid(_bocina_ref):
		return
	if vehiculo:
		_bocina_ref = _buscar_nodo_recursivo(vehiculo, "Sonidos")
	if _bocina_ref == null:
		_bocina_ref = _buscar_nodo_recursivo(vehiculo, "Sonido_dual")
	if _bocina_ref == null:
		_bocina_ref = _buscar_nodo_recursivo(get_tree().get_root(), "Sonidos")
	if _bocina_ref == null:
		_bocina_ref = _buscar_nodo_recursivo(get_tree().get_root(), "Sonido_dual")

func _ensure_direccionales() -> void:
	if _direccionales and is_instance_valid(_direccionales):
		if not vehiculo or not is_instance_valid(vehiculo) or vehiculo.is_ancestor_of(_direccionales):
			return
	_direccionales = null
	if vehiculo and is_instance_valid(vehiculo):
		_direccionales = _buscar_nodo_recursivo(vehiculo, "Direccionales")
	if _direccionales == null and is_inside_tree():
		_direccionales = _buscar_nodo_recursivo(get_tree().get_root(), "Direccionales")

func _buscar_nodo_recursivo(nodo: Node, nombre: String) -> Node:
	if nodo == null:
		return null
	if nodo.name == nombre:
		return nodo
	for hijo in nodo.get_children():
		var encontrado = _buscar_nodo_recursivo(hijo, nombre)
		if encontrado:
			return encontrado
	return null


func _asegurar_salida_post(jugador: Node, _vehiculo_ref: Node) -> void:
	# Esperar un par de frames cortos para dejar que ambos hijos terminen su lógica
	await get_tree().process_frame
	await get_tree().create_timer(0.05).timeout
	if jugador and is_instance_valid(jugador):
		# Asegurar UI
		_reactivar_ui_pie()
		if jugador.has_method("mostrar_interfaz_pie"):
			jugador.mostrar_interfaz_pie()

		# Mostrar el jugador
		if jugador.has_method("show"):
			jugador.show()

		# Re-habilitar procesamiento (CharacterBody3D y nodos en general)
		if jugador is Node:
			jugador.process_mode = Node.PROCESS_MODE_INHERIT

		# Reactivar collision shapes si existen
		var cs3 = jugador.find_child("CollisionShape3D", true, false)
		if cs3:
			cs3.set_deferred("disabled", false)
		var cs2 = jugador.find_child("CollisionShape2D", true, false)
		if cs2:
			cs2.set_deferred("disabled", false)

		# Remover excepciones de colisión con el vehículo si el jugador lo soporta
		if jugador.has_method("remove_collision_exception_with") and vehiculo and is_instance_valid(vehiculo):
			jugador.remove_collision_exception_with(vehiculo)

		# Restaurar cámara limpia del jugador
		if jugador.has_method("restaurar_camara_salida_vehiculo"):
			jugador.restaurar_camara_salida_vehiculo()
		else:
			var cam = jugador.find_child("Camera3D", true, false)
			if cam and cam is Camera3D:
				cam.make_current()

		# Forzar re-habilitación inmediata de colisiones y procesamiento del jugador
		if cs3:
			cs3.disabled = false
		if cs2:
			cs2.disabled = false

		# Asegurar process_mode activo
		if jugador and jugador is Node:
			jugador.process_mode = Node.PROCESS_MODE_INHERIT

		# Intentar remover excepciones de colisión con el vehículo si aplica
		if jugador.has_method("remove_collision_exception_with") and vehiculo and is_instance_valid(vehiculo):
			jugador.remove_collision_exception_with(vehiculo)
	else:
		# Si no tenemos referencia al jugador, intentar recuperarla desde el vehículo
		if vehiculo and vehiculo.has_method("get"):
			var jref = vehiculo.get("jugador_ref")
			if jref and jref != jugador:
				call_deferred("_asegurar_salida_post", jref, vehiculo)


func _on_boton_puertas_pressed() -> void:
	# Ubicar contenedor objetivo junto al TabMenu (botón de configuración)
	var menu_parent: Node = null
	if tab_menu:
		menu_parent = tab_menu.get_parent()
	else:
		menu_parent = get_node_or_null("SafeArea/Interface")

	if not menu_parent:
		push_warning("UIVehiculo: no se pudo ubicar la interfaz para mostrar 'Puertas'.")
		return

	var doors = menu_parent.get_node_or_null("PuertasFloating")
	if not doors:
		doors = VBoxContainer.new()
		doors.name = "PuertasFloating"
		doors.visible = true
		doors.custom_minimum_size = Vector2(220, 0)
		menu_parent.add_child(doors)

		# Posicionar junto al TabMenu si está disponible
		if tab_menu and tab_menu is Control and doors is Control:
			# Colocar ligeramente a la derecha del TabMenu
			doors.position = tab_menu.position + Vector2(48, 0)
		elif doors is Control:
			doors.position = Vector2(10, 10)

		# Asegurar que el contenedor reciba eventos y esté en frente
		if doors is Control:
			doors.mouse_filter = Control.MOUSE_FILTER_STOP
			var pd = doors.get_parent()
			if pd:
				pd.move_child(doors, pd.get_child_count() - 1)

	# Delegar creación de botones al script de BotonPuertas si está disponible
	var boton_puertas_node = null
	if panel_contenido:
		boton_puertas_node = panel_contenido.find_child("BotonPuertas", true, false)

	if boton_puertas_node and boton_puertas_node.has_method("populate_buttons"):
		boton_puertas_node.populate_buttons(doors, tab_menu)


func _on_puerta_pressed(idx: int) -> void:
	print("Puerta %d presionada" % (idx + 1))

# ════════════════════════════════════════════════════════════════════
#  UTILIDADES
# ════════════════════════════════════════════════════════════════════

func _actualizar_color_botones() -> void:
	# Actualizar estado visual del nuevo MotorSwitch
	if boton_motor and boton_motor.has_method("set_activo"):
		boton_motor.set_activo(_motor_activo)
		
	# Actualizar color/modulación del BtnEncender real según el estado del motor
	var btn_encender = find_child("BtnEncender", true, false) as Button
	if btn_encender:
		if _motor_activo:
			btn_encender.modulate = Color(0.92, 0.76, 0.42, 1.0) # Ámbar automotriz encendido
		else:
			btn_encender.modulate = Color(1.0, 1.0, 1.0, 1.0) # Blanco neutro apagado

	# Actualizar shader del botón de freno mano
	if boton_freno_mano and boton_freno_mano.material is ShaderMaterial:
		boton_freno_mano.material.set_shader_parameter("activo", _freno_mano_activo)

	# Actualizar shader del botón del baúl
	if boton_baul and boton_baul.material is ShaderMaterial:
		boton_baul.material.set_shader_parameter("activo", _baul_abierto)

func _usar_solo_screen_touch(event: InputEvent) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return true
	if DisplayServer.is_touchscreen_available():
		return true
	if ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false):
		return true
	return false

func _es_presion_primaria(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		if _usar_solo_screen_touch(event):
			return false
		var mb := event as InputEventMouseButton
		return mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	return false

func _es_inicio_presion(event: InputEvent) -> bool:
	return _es_presion_primaria(event)

func _es_fin_presion(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		if _usar_solo_screen_touch(event):
			return false
		var mb := event as InputEventMouseButton
		return mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed
	if event is InputEventScreenTouch:
		return not (event as InputEventScreenTouch).pressed
	return false

func _get_texto_marcha() -> String:
	if not is_instance_valid(_get_iv()):
		return "N"
	var m_base: String = _get_iv().marcha
	if m_base == "D" and _motor_ref and "_current_gear" in _motor_ref:
		return "D" + str(int(_motor_ref._current_gear) + 1)
	return m_base

func _actualizar_testigos_tablero() -> void:
	if testigo_motor:
		testigo_motor.text = "IGN"
		testigo_motor.add_theme_color_override("font_color", Color(0.90, 0.74, 0.36, 1.0) if _motor_activo else Color(0.42, 0.45, 0.48, 0.45))
	var fm = _get_iv().freno_mano if is_instance_valid(_get_iv()) else _freno_mano_activo
	_freno_mano_activo = fm
	if boton_freno_mano and boton_freno_mano.toggle_mode and boton_freno_mano.button_pressed != fm:
		boton_freno_mano.set_pressed_no_signal(fm)
	if testigo_fmano:
		testigo_fmano.text = "PRK"
		testigo_fmano.add_theme_color_override("font_color", Color(0.85, 0.35, 0.32, 1.0) if fm else Color(0.42, 0.45, 0.48, 0.45))
	if testigo_crucero:
		testigo_crucero.text = ("CRZ %d" % int(_vel_crucero_kmh)) if _crucero_activo else "CRZ"
		testigo_crucero.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94, 1.0) if _crucero_activo else Color(0.42, 0.45, 0.48, 0.45))
	if testigo_luces:
		testigo_luces.text = "LUX"
		testigo_luces.add_theme_color_override("font_color", Color(0.90, 0.74, 0.36, 1.0) if _luces_activas else Color(0.42, 0.45, 0.48, 0.45))

func _procesar_control_crucero(_delta: float) -> void:
	var iv = _get_iv()
	if not _crucero_activo or not is_instance_valid(vehiculo) or not is_instance_valid(iv):
		if is_instance_valid(iv):
			iv.set_meta("crucero_activo", false)
		return
	if iv.freno > 0.1 or iv.freno_mano or not _motor_activo or iv.marcha != "D":
		_crucero_activo = false
		iv.set_meta("crucero_activo", false)
		if boton_crucero:
			boton_crucero.set_pressed_no_signal(false)
			boton_crucero.text = "CRUCERO"
		if boton_modo_crucero:
			boton_modo_crucero.set_pressed_no_signal(false)
		return
	iv.set_meta("crucero_activo", true)
	var vel_actual = vehiculo.linear_velocity.length() * 3.6
	if vel_actual < _vel_crucero_kmh - 0.5:
		var err = clampf((_vel_crucero_kmh - vel_actual) / 10.0, 0.22, 0.95)
		iv.set_gas(err)
	elif vel_actual <= _vel_crucero_kmh + 0.5:
		iv.set_gas(0.12)
	else:
		iv.set_gas(0.0)

func _on_emergencia_toggled(activo: bool) -> void:
	_emergencia_activa = activo
	if activo:
		_dir_izq_activa = false
		_dir_der_activa = false
	_animar_toque_direccional(boton_emergencia, 0)
	if vehiculo:
		if "luces_emergencia" in vehiculo:
			vehiculo.set("luces_emergencia", activo)
		if "direccional_izquierda" in vehiculo:
			vehiculo.set("direccional_izquierda", activo)
		if "direccional_derecha" in vehiculo:
			vehiculo.set("direccional_derecha", activo)
	_ensure_direccionales()
	if _direccionales and is_instance_valid(_direccionales):
		if _direccionales.has_method("set_emergencia"):
			_direccionales.call("set_emergencia", activo)
		elif _direccionales.has_method("toggle_estacionarias"):
			var ya_act: bool = bool(_direccionales.get("_estacionarias_activas")) if "_estacionarias_activas" in _direccionales else false
			if ya_act != activo:
				_direccionales.call("toggle_estacionarias")
		elif _direccionales.has_method("toggle_emergencia"):
			_direccionales.call("toggle_emergencia")

func _buscar_faros_vehiculo() -> Node:
	if not is_instance_valid(vehiculo):
		return null
	var faros: Node = vehiculo.get_node_or_null("Luces/LucesDelanteras")
	if not is_instance_valid(faros):
		faros = vehiculo.get_node_or_null("Luces/Luces delanteras")
	if not is_instance_valid(faros):
		faros = vehiculo.find_child("LucesDelanteras", true, false)
	if not is_instance_valid(faros):
		faros = vehiculo.find_child("Luces delanteras", true, false)
	return faros

func _actualizar_ui_luces(modo: int, mostrar_toast: bool = false) -> void:
	_luces_activas = (modo > 0)
	var texto := "LUCES: OFF"
	var texto_toast := "LUCES: APAGADAS"
	if modo == 1:
		texto = "LUCES: BAJAS"
		texto_toast = "LUCES: BAJAS"
	elif modo >= 2:
		texto = "LUCES: ALTAS"
		texto_toast = "LUCES: ALTAS"
	if boton_luces:
		boton_luces.set_pressed_no_signal(_luces_activas)
		boton_luces.text = texto
	if testigo_luces:
		testigo_luces.text = "LUX"
		testigo_luces.add_theme_color_override("font_color", Color(0.90, 0.74, 0.36, 1.0) if _luces_activas else Color(0.42, 0.45, 0.48, 0.45))
	if mostrar_toast and label_toast_hud:
		label_toast_hud.text = texto_toast
		label_toast_hud.visible = true
		if _tween_toast and _tween_toast.is_valid():
			_tween_toast.kill()
		_tween_toast = create_tween()
		_tween_toast.tween_property(label_toast_hud, "modulate:a", 1.0, 0.15)
		_tween_toast.tween_interval(1.2)
		_tween_toast.tween_property(label_toast_hud, "modulate:a", 0.0, 0.30)
		_tween_toast.tween_callback(func(): label_toast_hud.visible = false)

func _sincronizar_estado_luces() -> void:
	var faros: Node = _buscar_faros_vehiculo()
	if is_instance_valid(faros) and "modo_luces" in faros:
		_actualizar_ui_luces(int(faros.get("modo_luces")), false)
	else:
		_actualizar_ui_luces(1 if _luces_activas else 0, false)

func _alternar_luces_vehiculo() -> void:
	var faros: Node = _buscar_faros_vehiculo()
	if is_instance_valid(faros) and faros.has_method("alternar_luces"):
		faros.call("alternar_luces")
		var modo_nuevo: int = int(faros.get("modo_luces")) if "modo_luces" in faros else (0 if _luces_activas else 1)
		_actualizar_ui_luces(modo_nuevo, true)
		return
	var nuevo_activo: bool = not _luces_activas
	_on_luces_toggled(nuevo_activo)
	_actualizar_ui_luces(1 if nuevo_activo else 0, true)

func _on_luces_toggled(activo: bool) -> void:
	var faros: Node = _buscar_faros_vehiculo()
	if is_instance_valid(faros) and faros.has_method("encender_luces"):
		var modo_obj: int = 1 if activo else 0
		faros.call("encender_luces", modo_obj)
		_actualizar_ui_luces(modo_obj, true)
		return
	_luces_activas = activo
	if vehiculo and vehiculo.has_method("_activar_luces"):
		vehiculo.call("_activar_luces", activo)
	if boton_luces:
		boton_luces.set_pressed_no_signal(activo)
		boton_luces.text = "LUCES: ON" if activo else "LUCES: OFF"

func _on_diferencial_toggled(activo: bool) -> void:
	_diferencial_activo = activo
	if vehiculo and "bloqueo_diferencial" in vehiculo:
		vehiculo.set("bloqueo_diferencial", activo)
	if is_instance_valid(_get_iv()) and "bloqueo_diferencial" in _get_iv():
		_get_iv().set("bloqueo_diferencial", activo)
	if boton_diferencial:
		boton_diferencial.text = "DIF. 6x4: LOCK" if activo else "DIF. 6x4"
	if label_toast_hud:
		label_toast_hud.text = "DIFERENCIAL 6x4: BLOQUEADO" if activo else "DIFERENCIAL 6x4: LIBRE"
		label_toast_hud.visible = true
		if _tween_toast and _tween_toast.is_valid():
			_tween_toast.kill()
		_tween_toast = create_tween()
		_tween_toast.tween_property(label_toast_hud, "modulate:a", 1.0, 0.15)
		_tween_toast.tween_interval(1.4)
		_tween_toast.tween_property(label_toast_hud, "modulate:a", 0.0, 0.35)
		_tween_toast.tween_callback(func(): label_toast_hud.visible = false)

func _on_toggle_gps_pressed() -> void:
	_gps_visible = not _gps_visible
	if _panel_gps:
		_panel_gps.visible = _gps_visible
	if _gps_viewport:
		_gps_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _gps_visible else SubViewport.UPDATE_DISABLED
	if boton_toggle_gps:
		boton_toggle_gps.text = "MAPA" if _gps_visible else "+ MAPA"

func _on_panel_gps_gui_input(event: InputEvent) -> void:
	var es_toque: bool = (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	var es_clic: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if es_toque or es_clic:
		if _panel_gps:
			_panel_gps.accept_event()
		_abrir_mapa_grande()

func _crear_btn_mapa_modal(texto: String, ancho: int, es_alerta: bool = false) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(ancho, 58)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		btn.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf") as Font)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", Color(0.88, 0.90, 0.93, 0.95))

	var sb_n := StyleBoxFlat.new()
	sb_n.set_corner_radius_all(10)
	sb_n.set_border_width_all(1)
	sb_n.content_margin_left = 14.0
	sb_n.content_margin_right = 14.0
	if es_alerta:
		sb_n.bg_color = Color(0.24, 0.10, 0.10, 0.92)
		sb_n.border_color = Color(0.78, 0.28, 0.26, 0.85)
	else:
		sb_n.bg_color = Color(0.08, 0.09, 0.11, 0.85)
		sb_n.border_color = Color(0.78, 0.81, 0.85, 0.22)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	if es_alerta:
		sb_h.bg_color = Color(0.78, 0.28, 0.26, 0.95)
	else:
		sb_h.bg_color = Color(0.14, 0.16, 0.19, 0.94)
		sb_h.border_color = Color(0.88, 0.68, 0.28, 0.88)

	var sb_p := sb_h.duplicate() as StyleBoxFlat
	sb_p.border_width_bottom = 2

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	return btn

func _abrir_mapa_grande() -> void:
	if is_instance_valid(_modal_mapa_grande):
		return
	var mapa_script := load("res://sistema_trafico_gps/GPSMapView2D.gd")
	if not mapa_script:
		return

	var modal := CanvasLayer.new()
	modal.name = "ModalMapaGrande"
	modal.layer = 95
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	_modal_mapa_grande = modal
	add_child(modal)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.04, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.modulate.a = 0.0
	modal.add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 26)
	backdrop.add_child(margin)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(1100, 680)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb_card := StyleBoxFlat.new()
	sb_card.bg_color = Color(0.06, 0.07, 0.08, 0.95)
	sb_card.set_border_width_all(1)
	sb_card.border_color = Color(0.78, 0.81, 0.85, 0.24)
	sb_card.set_corner_radius_all(18)
	sb_card.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb_card.shadow_size = 16
	sb_card.content_margin_left = 24.0
	sb_card.content_margin_right = 24.0
	sb_card.content_margin_top = 18.0
	sb_card.content_margin_bottom = 18.0
	card.add_theme_stylebox_override("panel", sb_card)
	margin.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	# --- CABECERA ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vbox.add_child(header)

	var lbl_tit := Label.new()
	lbl_tit.text = "MAPA DEL MUNDO"
	lbl_tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_tit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf"):
		lbl_tit.add_theme_font_override("font", load("res://recursos/fonts/Moderniz.otf") as Font)
	lbl_tit.add_theme_font_size_override("font_size", 32)
	lbl_tit.add_theme_color_override("font_color", Color(0.88, 0.90, 0.93, 0.95))
	header.add_child(lbl_tit)

	var btn_zoom_out := _crear_btn_mapa_modal("-", 68, false)
	var btn_zoom_in := _crear_btn_mapa_modal("+", 68, false)
	var btn_centrar := _crear_btn_mapa_modal("CENTRAR", 168, false)
	var btn_cerrar := _crear_btn_mapa_modal("CERRAR", 156, true)
	header.add_child(btn_zoom_out)
	header.add_child(btn_zoom_in)
	header.add_child(btn_centrar)
	header.add_child(btn_cerrar)

	# --- LIENZO INTERACTIVO DE MAPA ---
	var map_frame := PanelContainer.new()
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.clip_contents = true
	var sb_mf := StyleBoxFlat.new()
	sb_mf.bg_color = Color(0.04, 0.05, 0.07, 1.0)
	sb_mf.set_border_width_all(1)
	sb_mf.border_color = Color(0.88, 0.68, 0.28, 0.28)
	sb_mf.set_corner_radius_all(12)
	map_frame.add_theme_stylebox_override("panel", sb_mf)
	vbox.add_child(map_frame)

	var mapa_view: Control = mapa_script.new() as Control
	if mapa_view:
		if "modo_embebido" in mapa_view:
			mapa_view.set("modo_embebido", true)
		mapa_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map_frame.add_child(mapa_view)
		if mapa_view.has_method("configurar_objetivo") and is_instance_valid(vehiculo):
			mapa_view.call("configurar_objetivo", vehiculo)

		btn_zoom_in.pressed.connect(func():
			if is_instance_valid(mapa_view) and mapa_view.has_method("zoom_in"):
				mapa_view.call("zoom_in")
		)
		btn_zoom_out.pressed.connect(func():
			if is_instance_valid(mapa_view) and mapa_view.has_method("zoom_out"):
				mapa_view.call("zoom_out")
		)
		btn_centrar.pressed.connect(func():
			if is_instance_valid(mapa_view) and mapa_view.has_method("centrar_en_jugador"):
				mapa_view.call("centrar_en_jugador")
		)

	# --- LEYENDA COMPACTA ---
	var leyenda := HBoxContainer.new()
	leyenda.alignment = BoxContainer.ALIGNMENT_CENTER
	leyenda.add_theme_constant_override("separation", 18)
	vbox.add_child(leyenda)

	var items_leyenda := [
		["PARQUEO", "res://recursos/iconos_mapa/ico_estacionamiento.svg", Color(0.35, 0.72, 0.98, 1.0)],
		["MECANICO", "res://recursos/iconos_mapa/ico_mecanico.svg", Color(0.95, 0.62, 0.25, 1.0)],
		["MENSAJERIA", "res://recursos/iconos_mapa/ico_mensajeria.svg", Color(0.88, 0.68, 0.28, 1.0)],
		["CARGA", "res://recursos/iconos_mapa/ico_carga.svg", Color(0.28, 0.88, 0.52, 1.0)],
		["DESCARGA", "res://recursos/iconos_mapa/ico_descarga.svg", Color(0.45, 0.82, 0.98, 1.0)],
		["TRAILER", "res://recursos/iconos_mapa/ico_alquiler_trailer.svg", Color(0.82, 0.58, 0.96, 1.0)],
		["GASOLINA", "res://recursos/iconos_mapa/ico_gasolinera.svg", Color(0.96, 0.40, 0.38, 1.0)],
		["CHECKPOINT", "res://recursos/iconos_mapa/ico_checkpoint.svg", Color(1.0, 0.82, 0.30, 1.0)],
	]
	var font_ley: Font = load("res://recursos/fonts/Moderniz.otf") as Font if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null
	for it in items_leyenda:
		var item_hb := HBoxContainer.new()
		item_hb.add_theme_constant_override("separation", 6)
		var ruta_ico: String = str(it[1])
		if ResourceLoader.exists(ruta_ico):
			var ico_tr := TextureRect.new()
			ico_tr.custom_minimum_size = Vector2(20, 20)
			ico_tr.texture = load(ruta_ico) as Texture2D
			ico_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico_tr.modulate = it[2] as Color
			item_hb.add_child(ico_tr)
		var lbl_it := Label.new()
		lbl_it.text = str(it[0])
		if font_ley:
			lbl_it.add_theme_font_override("font", font_ley)
		lbl_it.add_theme_font_size_override("font_size", 14)
		lbl_it.add_theme_color_override("font_color", Color(0.76, 0.80, 0.86, 0.90))
		item_hb.add_child(lbl_it)
		leyenda.add_child(item_hb)

	btn_cerrar.pressed.connect(func(): _cerrar_mapa_grande(backdrop))

	# Entrada suave con Tween
	await get_tree().process_frame
	if not is_instance_valid(card):
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.92, 0.92)
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(backdrop, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _cerrar_mapa_grande(backdrop: Control) -> void:
	if not is_instance_valid(_modal_mapa_grande):
		return
	var modal_ref := _modal_mapa_grande
	_modal_mapa_grande = null
	if is_instance_valid(backdrop):
		var tw := create_tween()
		tw.tween_property(backdrop, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.finished.connect(func():
			if is_instance_valid(modal_ref):
				modal_ref.queue_free()
		)
	else:
		modal_ref.queue_free()

func _cerrar_menu_cabina() -> void:
	if _menu_desplegado:
		_menu_desplegado = false
		_animar_menu()

func _on_crucero_toggled(activo: bool) -> void:
	var iv = _get_iv()
	if not vehiculo or not is_instance_valid(iv):
		_crucero_activo = false
		if is_instance_valid(iv):
			iv.set_meta("crucero_activo", false)
		if boton_crucero:
			boton_crucero.set_pressed_no_signal(false)
		if boton_modo_crucero:
			boton_modo_crucero.set_pressed_no_signal(false)
		return
	var vel_actual = vehiculo.linear_velocity.length() * 3.6
	if activo and vel_actual >= 10.0 and iv.marcha == "D" and _motor_activo:
		_crucero_activo = true
		_vel_crucero_kmh = roundf(vel_actual)
		iv.set_meta("crucero_activo", true)
		if boton_crucero:
			boton_crucero.set_pressed_no_signal(true)
			boton_crucero.text = "CRZ: %d KM/H" % int(_vel_crucero_kmh)
		if boton_modo_crucero:
			boton_modo_crucero.set_pressed_no_signal(true)
		if label_toast_hud:
			label_toast_hud.text = "CRUCERO ACTIVADO: %d KM/H" % int(_vel_crucero_kmh)
			label_toast_hud.visible = true
			if _tween_toast and _tween_toast.is_valid():
				_tween_toast.kill()
			_tween_toast = create_tween()
			_tween_toast.tween_property(label_toast_hud, "modulate:a", 1.0, 0.15)
			_tween_toast.tween_interval(1.4)
			_tween_toast.tween_property(label_toast_hud, "modulate:a", 0.0, 0.35)
			_tween_toast.tween_callback(func(): label_toast_hud.visible = false)
	else:
		_crucero_activo = false
		iv.set_meta("crucero_activo", false)
		iv.set_gas(0.0)
		if boton_crucero:
			boton_crucero.set_pressed_no_signal(false)
			boton_crucero.text = "CRUCERO"
		if boton_modo_crucero:
			boton_modo_crucero.set_pressed_no_signal(false)
		if activo and label_toast_hud:
			label_toast_hud.text = "CRUCERO: REQUIERE ≥ 10 KM/H EN DRIVE"
			label_toast_hud.visible = true
			if _tween_toast and _tween_toast.is_valid():
				_tween_toast.kill()
			_tween_toast = create_tween()
			_tween_toast.tween_property(label_toast_hud, "modulate:a", 1.0, 0.15)
			_tween_toast.tween_interval(1.6)
			_tween_toast.tween_property(label_toast_hud, "modulate:a", 0.0, 0.35)
			_tween_toast.tween_callback(func(): label_toast_hud.visible = false)

func _on_plumillas_toggled(activo: bool) -> void:
	_plumillas_activas = activo
	if InputVehiculo:
		InputVehiculo.plumillas = activo
	if is_instance_valid(vehiculo) and vehiculo.has_method("set_plumillas"):
		vehiculo.call("set_plumillas", activo)
	if boton_plumillas:
		boton_plumillas.text = "PLUMILLAS: ON" if activo else "PLUMILLAS"

func _on_remolque_cabina_pressed() -> void:
	if not vehiculo:
		return
	var eng = vehiculo.find_child("Enganche", true, false)
	if not eng:
		eng = vehiculo.find_child("QuintaRueda", true, false)
	if eng and "conectado" in eng:
		if eng.conectado:
			if eng.has_method("soltar"):
				eng.call("soltar")
		else:
			if has_node("/root/NotificationManager"):
				get_node("/root/NotificationManager").notificar_exito("Retrocede suave hacia el Kingpin del tráiler para acoplar la quinta rueda.")

func _sincronizar_estado_motor() -> void:
	if is_instance_valid(_get_iv()):
		# Leer el estado real en el singleton y reflejarlo en la UI
		_motor_activo = bool(_get_iv().get("motor_encendido"))
	else:
		_motor_activo = false

# ════════════════════════════════════════════════════════════════════
#  MENÚ DESPLEGABLE
# ════════════════════════════════════════════════════════════════════

func _configurar_menu_desplegable() -> void:
	if not panel_contenido or not tab_menu:
		return
	
	# Inicialmente ocultar el panel
	panel_contenido.visible = false
	panel_contenido.modulate.a = 0.0
	panel_contenido.scale = Vector2(0.8, 0.8)
	_menu_desplegado = false
	
	# Si tab_menu es un botón, usar su señal nativa `pressed`
	if tab_menu is BaseButton:
		if not tab_menu.pressed.is_connected(_toggle_menu):
			tab_menu.pressed.connect(_toggle_menu)
	elif not tab_menu.gui_input.is_connected(_on_tab_menu_input):
		tab_menu.gui_input.connect(_on_tab_menu_input)

func _on_tab_menu_input(event: InputEvent) -> void:
	if _es_inicio_presion(event):
		var ahora_ms = Time.get_ticks_msec()
		if ahora_ms - _ultimo_toggle_menu_ms < COOLDOWN_MENU_MS:
			return
		_ultimo_toggle_menu_ms = ahora_ms
		_toggle_menu()
		get_viewport().set_input_as_handled()

func _toggle_menu() -> void:
	_menu_desplegado = not _menu_desplegado
	_animar_menu()

func _animar_menu() -> void:
	if not panel_contenido:
		return
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_parallel(true)
	
	if tab_menu and tab_menu is Control:
		(tab_menu as Control).modulate = Color(1.0, 0.85, 0.55, 1.0) if _menu_desplegado else Color(1.0, 1.0, 1.0, 1.0)
	if _menu_desplegado:
		# Mostrar el menú con animación
		panel_contenido.visible = true
		tween.tween_property(panel_contenido, "modulate:a", 1.0, duracion_animacion)
		tween.tween_property(panel_contenido, "scale", Vector2(1.0, 1.0), duracion_animacion)
	else:
		# Ocultar el menú con animación
		tween.tween_property(panel_contenido, "modulate:a", 0.0, duracion_animacion)
		tween.tween_property(panel_contenido, "scale", Vector2(0.85, 0.85), duracion_animacion)
		tween.chain().tween_callback(func(): panel_contenido.visible = false)


# ════════════════════════════════════════════════════════════════════
#  SISTEMA DE OPACIDAD Y MODO CINE / GRABACIÓN DE VIDEO
# ════════════════════════════════════════════════════════════════════

func _configurar_opacidad_hud() -> void:
	if boton_ocultar_hud:
		if not boton_ocultar_hud.gui_input.is_connected(_on_boton_ocultar_hud_gui_input):
			boton_ocultar_hud.gui_input.connect(_on_boton_ocultar_hud_gui_input)
	
	if boton_restaurar_hud:
		if not boton_restaurar_hud.pressed.is_connected(_on_boton_restaurar_hud_pressed):
			boton_restaurar_hud.pressed.connect(_on_boton_restaurar_hud_pressed)
		if not boton_restaurar_hud.mouse_entered.is_connected(_on_boton_restaurar_mouse_entered):
			boton_restaurar_hud.mouse_entered.connect(_on_boton_restaurar_mouse_entered)
		if not boton_restaurar_hud.mouse_exited.is_connected(_on_boton_restaurar_mouse_exited):
			boton_restaurar_hud.mouse_exited.connect(_on_boton_restaurar_mouse_exited)

	if slider_opacidad:
		if not slider_opacidad.value_changed.is_connected(_on_slider_opacidad_changed):
			slider_opacidad.value_changed.connect(_on_slider_opacidad_changed)

	var btn_p100 = find_child("BtnPreset100", true, false) as Button
	if btn_p100 and not btn_p100.pressed.is_connected(_on_btn_preset_100):
		btn_p100.pressed.connect(_on_btn_preset_100)
	var btn_p50 = find_child("BtnPreset50", true, false) as Button
	if btn_p50 and not btn_p50.pressed.is_connected(_on_btn_preset_50):
		btn_p50.pressed.connect(_on_btn_preset_50)
	var btn_p20 = find_child("BtnPreset20", true, false) as Button
	if btn_p20 and not btn_p20.pressed.is_connected(_on_btn_preset_20):
		btn_p20.pressed.connect(_on_btn_preset_20)
	var btn_p0 = find_child("BtnPreset0", true, false) as Button
	if btn_p0 and not btn_p0.pressed.is_connected(_on_btn_preset_0):
		btn_p0.pressed.connect(_on_btn_preset_0)

	var btn_cerrar = find_child("BtnCerrarOpacidad", true, false) as Button
	if btn_cerrar and not btn_cerrar.pressed.is_connected(_cerrar_panel_opacidad):
		btn_cerrar.pressed.connect(_cerrar_panel_opacidad)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		var cel = get_tree().get_first_node_in_group("celular")
		if not cel and CelularUI.instance:
			cel = CelularUI.instance
		if cel and cel.has_method("toggle_phone"):
			cel.call("toggle_phone")
		elif has_node("/root/MenuSystem"):
			get_node("/root/MenuSystem").call("alternar_pausa")
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H or event.keycode == KEY_F1:
			_alternar_modo_grabacion()
			get_viewport().set_input_as_handled()
			return
		elif event.keycode == KEY_O and event.ctrl_pressed:
			_toggle_panel_opacidad()
			get_viewport().set_input_as_handled()
			return

	# Atajos exclusivos de conducción en Modo PC (independientes de móvil)
	if event is InputEventKey and _es_modo_pc() and not _en_campo_texto():
		var k: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		# Bocina momentánea con tecla T
		if k == KEY_T and not event.echo:
			if event.pressed:
				_on_bocina_down()
			else:
				_on_bocina_up()
			get_viewport().set_input_as_handled()
			return

		# Evitar que Espacio (freno de mano) dispare ui_accept en botones del HUD
		if k == KEY_SPACE:
			get_viewport().set_input_as_handled()
			return

		if event.pressed and not event.echo:
			match k:
				KEY_V:
					_on_cambiar_camara()
					get_viewport().set_input_as_handled()
				KEY_F:
					_on_boton_salir()
					get_viewport().set_input_as_handled()
				KEY_J:
					var iv_fm = _get_iv()
					var nuevo_fm: bool = not (is_instance_valid(iv_fm) and bool(iv_fm.get("freno_motor")))
					if boton_freno_motor and boton_freno_motor.toggle_mode:
						boton_freno_motor.set_pressed_no_signal(nuevo_fm)
					_on_freno_motor_toggled(nuevo_fm)
					get_viewport().set_input_as_handled()
				KEY_Q:
					_on_direccional_izquierda()
					get_viewport().set_input_as_handled()
				KEY_E:
					_on_direccional_derecha()
					get_viewport().set_input_as_handled()
				KEY_Z:
					_alternar_luces_vehiculo()
					get_viewport().set_input_as_handled()
				KEY_L:
					var nuevo_plu: bool = not _plumillas_activas
					if boton_plumillas:
						boton_plumillas.button_pressed = nuevo_plu
					else:
						_on_plumillas_toggled(nuevo_plu)
					get_viewport().set_input_as_handled()
				KEY_G:
					var nuevo_em: bool = not _emergencia_activa
					if boton_emergencia:
						boton_emergencia.button_pressed = nuevo_em
					else:
						_on_emergencia_toggled(nuevo_em)
					get_viewport().set_input_as_handled()
				KEY_C:
					_on_crucero_toggled(not _crucero_activo)
					get_viewport().set_input_as_handled()
				KEY_U:
					var nuevo_dif: bool = not _diferencial_activo
					if boton_diferencial:
						boton_diferencial.button_pressed = nuevo_dif
					else:
						_on_diferencial_toggled(nuevo_dif)
					get_viewport().set_input_as_handled()
				KEY_M:
					_abrir_mapa_grande()
					get_viewport().set_input_as_handled()

func _on_boton_ocultar_hud_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_toggle_panel_opacidad()
			get_viewport().set_input_as_handled()
			return
		if _usar_solo_screen_touch(event):
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_tiempo_presion_ocultar_ms = Time.get_ticks_msec()
			else:
				var duracion = Time.get_ticks_msec() - _tiempo_presion_ocultar_ms
				if duracion >= 450:
					_toggle_panel_opacidad()
				else:
					_ciclar_preset_opacidad()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_tiempo_presion_ocultar_ms = Time.get_ticks_msec()
		else:
			var duracion = Time.get_ticks_msec() - _tiempo_presion_ocultar_ms
			if duracion >= 450:
				_toggle_panel_opacidad()
			else:
				_ciclar_preset_opacidad()
			get_viewport().set_input_as_handled()

func _alternar_modo_grabacion() -> void:
	if _opacidad_actual <= 0.05:
		aplicar_opacidad_hud(1.0, true)
	else:
		aplicar_opacidad_hud(0.0, true)

func _ciclar_preset_opacidad() -> void:
	_indice_preset_opacidad = (_indice_preset_opacidad + 1) % OPACIDAD_PRESETS.size()
	aplicar_opacidad_hud(OPACIDAD_PRESETS[_indice_preset_opacidad], true)

func _on_btn_preset_100() -> void:
	aplicar_opacidad_hud(1.0, true)

func _on_btn_preset_50() -> void:
	aplicar_opacidad_hud(0.50, true)

func _on_btn_preset_20() -> void:
	aplicar_opacidad_hud(0.20, true)

func _on_btn_preset_0() -> void:
	aplicar_opacidad_hud(0.0, true)
	_cerrar_panel_opacidad()

func _on_slider_opacidad_changed(value: float) -> void:
	aplicar_opacidad_hud(value / 100.0, false)

func _on_boton_restaurar_hud_pressed() -> void:
	aplicar_opacidad_hud(1.0, true)

func _on_boton_restaurar_mouse_entered() -> void:
	if boton_restaurar_hud and boton_restaurar_hud.visible:
		var t = create_tween()
		t.tween_property(boton_restaurar_hud, "modulate:a", 0.9, 0.15)

func _on_boton_restaurar_mouse_exited() -> void:
	if boton_restaurar_hud and boton_restaurar_hud.visible and _opacidad_actual <= 0.05:
		var t = create_tween()
		t.tween_property(boton_restaurar_hud, "modulate:a", 0.25, 0.2)

func aplicar_opacidad_hud(valor: float, animar: bool = true) -> void:
	_opacidad_actual = clampf(valor, 0.0, 1.0)
	
	if slider_opacidad and not slider_opacidad.has_focus():
		slider_opacidad.set_value_no_signal(roundi(_opacidad_actual * 100.0))
	if label_porcentaje_opacidad:
		label_porcentaje_opacidad.text = "Opacidad actual: %d%%" % roundi(_opacidad_actual * 100.0)
	
	for i in range(OPACIDAD_PRESETS.size()):
		if is_equal_approx(_opacidad_actual, OPACIDAD_PRESETS[i]):
			_indice_preset_opacidad = i
			break
	
	# Recopilar contenedor principal del HUD para modular sin duplicar alpha en nodos hijos
	var nodos_hud: Array[CanvasItem] = []
	var sa = get_node_or_null("SafeArea") as CanvasItem
	if sa:
		nodos_hud.append(sa)
	
	var duracion = 0.25 if animar else 0.0
	if _tween_opacidad and _tween_opacidad.is_valid():
		_tween_opacidad.kill()
	
	if animar:
		_tween_opacidad = create_tween()
		_tween_opacidad.set_parallel(true)
		_tween_opacidad.set_ease(Tween.EASE_OUT)
		_tween_opacidad.set_trans(Tween.TRANS_QUAD)
		for nodo in nodos_hud:
			if is_instance_valid(nodo):
				_tween_opacidad.tween_property(nodo, "modulate:a", _opacidad_actual, duracion)
	else:
		for nodo in nodos_hud:
			if is_instance_valid(nodo):
				nodo.modulate.a = _opacidad_actual
	
	# Botón de restauración flotante para salir del modo grabación
	if boton_restaurar_hud:
		if _opacidad_actual <= 0.05:
			boton_restaurar_hud.visible = true
			if animar:
				var t_btn = create_tween()
				t_btn.tween_property(boton_restaurar_hud, "modulate:a", 0.25, 0.3)
			else:
				boton_restaurar_hud.modulate.a = 0.25
		else:
			boton_restaurar_hud.visible = false
			boton_restaurar_hud.modulate.a = 0.0
	
	# Control de clicks accidentales en botones secundarios si está 100% oculto
	var menu_ctrl = get_node_or_null("Control") as Control
	if menu_ctrl:
		menu_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE if _opacidad_actual <= 0.05 else Control.MOUSE_FILTER_PASS

	_mostrar_toast_hud()

func _mostrar_toast_hud() -> void:
	if not label_toast_hud:
		return
	
	var porcentaje = roundi(_opacidad_actual * 100.0)
	var mensaje = ""
	if porcentaje <= 0:
		mensaje = "INTERFAZ OCULTA (Presiona H o toca HUD para restaurar)"
	elif porcentaje <= 20:
		mensaje = "OPACIDAD HUD: %d%%" % porcentaje
	elif porcentaje <= 55:
		mensaje = "OPACIDAD HUD: %d%%" % porcentaje
	else:
		mensaje = "OPACIDAD HUD: %d%%" % porcentaje
	
	label_toast_hud.text = mensaje
	label_toast_hud.visible = true
	
	if _tween_toast and _tween_toast.is_valid():
		_tween_toast.kill()
		
	_tween_toast = create_tween()
	_tween_toast.tween_property(label_toast_hud, "modulate:a", 1.0, 0.2)
	_tween_toast.tween_interval(1.8)
	_tween_toast.tween_property(label_toast_hud, "modulate:a", 0.0, 0.4)
	_tween_toast.tween_callback(func(): label_toast_hud.visible = false)

func _toggle_panel_opacidad() -> void:
	if not panel_opacidad_hud:
		return
	if panel_opacidad_hud.visible:
		_cerrar_panel_opacidad()
	else:
		_abrir_panel_opacidad()

func _abrir_panel_opacidad() -> void:
	if not panel_opacidad_hud:
		return
	panel_opacidad_hud.visible = true
	panel_opacidad_hud.modulate.a = 0.0
	panel_opacidad_hud.scale = Vector2(0.85, 0.85)
	if slider_opacidad:
		slider_opacidad.set_value_no_signal(roundi(_opacidad_actual * 100.0))
	if label_porcentaje_opacidad:
		label_porcentaje_opacidad.text = "Opacidad actual: %d%%" % roundi(_opacidad_actual * 100.0)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(panel_opacidad_hud, "modulate:a", 1.0, 0.25)
	tween.tween_property(panel_opacidad_hud, "scale", Vector2(1.0, 1.0), 0.25)

func _cerrar_panel_opacidad() -> void:
	if not panel_opacidad_hud or not panel_opacidad_hud.visible:
		return
	var tween = create_tween()
	tween.set_parallel(true)
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(panel_opacidad_hud, "modulate:a", 0.0, 0.2)
	tween.tween_property(panel_opacidad_hud, "scale", Vector2(0.85, 0.85), 0.2)
	tween.chain().tween_callback(func(): panel_opacidad_hud.visible = false)


func _crear_boton_chat_vehiculo() -> void:
	var barra := find_child("BarraRapidaSuperior", true, false)
	if not barra or barra.get_node_or_null("BtnChatVeh") != null:
		return
	var btn := Button.new()
	btn.name = "BtnChatVeh"
	btn.text = ""
	btn.tooltip_text = "Chat Global y Privado"
	btn.custom_minimum_size = Vector2(56, 56)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.82)
	sb.border_color = Color(0.88, 0.68, 0.28, 0.65)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 5
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.14, 0.12, 0.08, 0.92)
	sb_h.border_color = Color(1.0, 0.80, 0.40, 0.95)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_color_override("icon_normal_color", Color(0.88, 0.68, 0.28, 0.95))
	var ms := get_node_or_null("/root/MenuSystem")
	if ms and ms.has_method("crear_icono_chat"):
		btn.icon = ms.crear_icono_chat(28)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 28)
	btn.pressed.connect(func() -> void:
		var m := get_node_or_null("/root/MenuSystem")
		if m and m.has_method("abrir_chat"):
			m.abrir_chat()
	)
	barra.add_child(btn)




