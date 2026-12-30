@tool
extends CanvasLayer
class_name CelularUI

static var instance: CelularUI = null

# ══════════════════════════════════════════════════════════════════════════════
#  CelularUI.gd  |  Nuestra Tierra — Movil Premium UI v3.0
#  Diseno: iOS 17 / Material You  |  Glassmorphism dark
# ══════════════════════════════════════════════════════════════════════════════

# ─── Paleta de colores global (Estilo Glassmorphism UIVehiculo) ────────────────
const C_BG          := Color(0.06, 0.07, 0.08, 0.95)   # Dark slate glass de UIVehiculo
const C_SURFACE     := Color(0.08, 0.09, 0.11, 0.85)   # Panel vidrio oscuro
const C_SURFACE2    := Color(0.11, 0.12, 0.15, 0.90)   # Tarjetas secundarias
const C_BORDER      := Color(0.78, 0.81, 0.85, 0.20)   # Borde metalico/frosty sutil (1px)
const C_ACCENT      := Color(0.20, 0.60, 1.00, 1.00)   # Azul electrico neón
const C_ACCENT2     := Color(0.55, 0.25, 1.00, 1.00)   # Violeta
const C_GREEN       := Color(0.14, 0.85, 0.45, 1.00)   # Verde esmeralda estado
const C_YELLOW      := Color(1.00, 0.78, 0.10, 1.00)
const C_RED         := Color(0.95, 0.22, 0.22, 1.00)
const C_ORANGE      := Color(1.00, 0.50, 0.10, 1.00)
const C_AMBER       := Color(0.88, 0.68, 0.28, 0.92)   # Ámbar dorado UIVehiculo
const C_TEXT        := Color(0.95, 0.96, 0.98, 1.00)   # Blanco nítido de alto contraste
const C_TEXT_DIM    := Color(0.68, 0.72, 0.76, 0.90)   # Gris metálico legible
const C_SHADOW      := Color(0.00, 0.00, 0.00, 0.65)

# ─── Referencias ────────────────────────────────────────────────────────────
var player: CharacterBody3D = null
var gps_line = null  # GPSRutaLinea — sin tipo para evitar error si el script tiene problemas

# ─── Estado celular ──────────────────────────────────────────────────────────
var is_open: bool          = false
var _ready_msec: int       = 0
var current_app: String    = "home"
var target_y_offset: float = 1200.0
var current_y_offset: float= 1200.0
var phone_scale: float     = 1.0

# ─── Exported UI Settings (Editor & Runtime Configurable) ────────────────────

@export_group("Vista Previa en Editor 👁️")
@export var mostrar_en_editor: bool = true:
	set(val):
		mostrar_en_editor = val
		if Engine.is_editor_hint() and is_instance_valid(phone_frame):
			phone_frame.visible = val
			phone_frame.modulate.a = 1.0 if val else 0.0
			_actualizar_posicion_tableta()

@export_enum("home", "waze", "bank", "fletes", "music", "garage", "jobs", "missions", "soporte", "settings", "drone", "gallery", "videos") var vista_previa_app: String = "home":
	set(val):
		vista_previa_app = val
		current_app = val
		if is_inside_tree():
			_switch_app(val)

@export_group("App Home (Pantalla Principal)")
@export var home_icon_size: float = 176.0:
	set(val):
		home_icon_size = val
		if is_inside_tree() and current_app == "home":
			_switch_app("home")

@export var home_grid_columns: int = 4:
	set(val):
		home_grid_columns = val
		if is_inside_tree() and current_app == "home":
			_switch_app("home")

@export var home_grid_h_separation: int = 24:
	set(val):
		home_grid_h_separation = val
		if is_inside_tree() and current_app == "home":
			_switch_app("home")

@export var home_grid_v_separation: int = 22:
	set(val):
		home_grid_v_separation = val
		if is_inside_tree() and current_app == "home":
			_switch_app("home")

@export_group("App Banco - Canje")
@export var bank_canje_button_height: float = 135.0:
	set(val):
		bank_canje_button_height = val
		if is_inside_tree() and bank_active_tab == "cambio":
			_switch_bank_tab("cambio")

@export var bank_canje_h_separation: int = 12:
	set(val):
		bank_canje_h_separation = val
		if is_inside_tree() and bank_active_tab == "cambio":
			_switch_bank_tab("cambio")

@export var bank_canje_v_separation: int = 12:
	set(val):
		bank_canje_v_separation = val
		if is_inside_tree() and bank_active_tab == "cambio":
			_switch_bank_tab("cambio")

@export_group("App Música")
@export var music_font_size: int = 20:
	set(val):
		music_font_size = val
		if is_inside_tree() and current_app == "music":
			_switch_app("music")

@export var music_song_item_height: float = 54.0:
	set(val):
		music_song_item_height = val
		if is_inside_tree() and current_app == "music":
			_switch_app("music")

@export_group("App Waze GPS")
@export var waze_search_bar_height: float = 48.0:
	set(val):
		waze_search_bar_height = val
		if is_inside_tree() and current_app == "waze":
			_switch_app("waze")

@export_group("App Garaje")
@export var garage_card_height: float = 120.0:
	set(val):
		garage_card_height = val
		if is_inside_tree() and current_app == "garage":
			_switch_app("garage")

@export_group("App Trabajos")
@export var jobs_card_height: float = 110.0:
	set(val):
		jobs_card_height = val
		if is_inside_tree() and current_app == "jobs":
			_switch_app("jobs")

# ─── Nodos principales ───────────────────────────────────────────────────────
var phone_frame: PanelContainer
var status_time_label: Label
var status_battery_label: Label
var status_signal_label: Label
var open_button: Button
var open_button_icon: TextureRect = null
var screen_panel: Panel

# ─── Estado de Senal Movil 3G/4G/5G ─────────────────────────────────────────
var signal_type: String = "5G"       # "5G", "4G", "3G", "E", "SIN SENAL"
var signal_bars: int = 4             # 1 a 4 barras
var _signal_timer: float = 0.0
var _signal_change_interval: float = 4.0

# ─── Contenedores de apps ────────────────────────────────────────────────────
var app_container_home: Control
var app_container_waze: Control
var app_container_settings: Control
var _settings_categoria_actual: String = ""
var app_container_bank: Control
var app_container_music: Control
var app_container_garage: Control
var app_container_jobs: Control
var app_container_fletes: Control = null
var app_container_missions: Control = null
var app_container_support: Control = null
var app_container_drone: Control = null
var app_container_gallery: Control = null
var app_container_videos: Control = null
var _active_drone: Node = null
var _soporte_unread_count: int = 0
var _home_soporte_badge: Control = null
var _hud_open_button_badge: Control = null
var _hud_blink_tween: Tween = null

# ─── GPS & UI Waze ───────────────────────────────────────────────────────────
var minimap_viewport: SubViewport  = null
var minimap_camera: Camera3D       = null
var follow_player_camera: bool     = true
var recenter_button: Button        = null
var search_line_edit: LineEdit     = null
var search_dropdown_container: ScrollContainer = null
var search_dropdown_list: VBoxContainer        = null
var active_waze_category: String   = "TODOS"
var _gps_heading: float = 0.0

# NUEVO: Referencias para trazar la ruta sobre el minimapa 3D
var ruta_activa_3d: PackedVector3Array = PackedVector3Array()
var linea_gps_2d: Line2D = null
var _linea_gps_borde_2d: Line2D = null
var dest_marker_2d: Panel = null
var player_dot_2d: Panel = null  # Marcador 2D de posicion del jugador en el GPS
var _red_vial_container: Control = null # Contenedor para dibujo de carriles Path3D de la ciudad
var _red_vial_lines: Dictionary = {} # lane_node -> Line2D
var _cached_waze_lanes: Array = []
var _waze_lane_scan_timer: float = 0.0

# Optimizaciones de CPU
var _gps_update_timer: float = 0.0
const GPS_UPDATE_INTERVAL: float = 0.08 # Actualizar línea 2D ~12 veces por segundo
var _last_minute: int = -1
var _last_battery_pct: int = -1
var _gps_dest_check_timer: float = 0.0
var _coords_label_cache: Label = null
var _last_vp_size: Vector2 = Vector2.ZERO
var _cam_cull_check_timer: float = 0.0

# ─── Labels de datos ─────────────────────────────────────────────────────────
var bank_money_label: Label
var bank_emeralds_label: Label
var bank_inv_label: Label
var bank_loan_label: Label
var bank_nav_hbox: HBoxContainer
var bank_active_tab: String = "cambio"
var music_track_label: Label
var music_artist_label: Label
var music_progress_bar: ProgressBar

# ─── Estado de Bateria (decorativa, sin cargador) ───────────────────────────
var battery_level: float = 100.0

# ─── Estado de Tarjetas VIP ───────────────────────────────────────────────────
var bank_equipped_card: String = "clasica" # "clasica", "reciclaje", "obsidian"
var bank_purchased_cards: Array = ["clasica"]

# ─── Helpers Banco ────────────────────────────────────────────────────────────
func _obtener_dinero_jugador() -> int:
	if is_instance_valid(player) and "dinero_conductor" in player:
		return int(player.dinero_conductor)
	return 0

func _modificar_dinero_jugador(monto: int) -> void:
	if is_instance_valid(player):
		if player.has_method("agregar_dinero_conductor"):
			player.agregar_dinero_conductor(monto)
		elif "dinero_conductor" in player:
			player.dinero_conductor += monto
	if is_inside_tree() and current_app == "bank":
		_switch_app("bank")

func _mostrar_notificacion_banco(msg: String) -> void:
	if is_inside_tree() and is_instance_valid(app_container_bank):
		_mostrar_toast_canje(app_container_bank, msg)

func _mostrar_toast_canje(parent: Control, msg: String) -> void:
	if not is_instance_valid(parent): return
	var toast = PanelContainer.new()
	toast.custom_minimum_size = Vector2(0, 60)
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.10, 0.18, 0.95)
	st.corner_radius_top_left = 14; st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14; st.corner_radius_bottom_right = 14
	st.border_width_left = 2; st.border_width_top = 2; st.border_width_right = 2; st.border_width_bottom = 2
	st.border_color = Color(1.00, 0.45, 0.00, 0.90)
	toast.add_theme_stylebox_override("panel", st)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16); margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8); margin.add_theme_constant_override("margin_bottom", 8)
	toast.add_child(margin)
	
	var lbl = Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	if _font: lbl.add_theme_font_override("font", _font)
	margin.add_child(lbl)
	
	parent.add_child(toast)
	toast.scale = Vector2(0.8, 0.8)
	toast.pivot_offset = Vector2(300, 30)
	var tw = toast.create_tween().set_parallel(true)
	tw.tween_property(toast, "scale", Vector2(1.0, 1.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw_fade = toast.create_tween()
	tw_fade.tween_interval(2.5)
	tw_fade.tween_property(toast, "modulate:a", 0.0, 0.5)
	tw_fade.tween_callback(func(): toast.queue_free())

# ─── Destinos GPS (Nuestra Tierra) ──────────────────────────────────────────
var destinations: Dictionary = {
	"📍 Casa / Residencia"        : Vector3(0.0,   1.5,   0.0),
	"⛽ Gasolinera Norte"          : Vector3(-80.0, 0.0,  45.0),
	"🛠️ Taller Mecanico"         : Vector3(-50.0, 0.0, -35.0),
	"🛞 Taller de Rines"           : Vector3(-25.0, 0.0, -10.0),
	"🏢 Concesionario Central"    : Vector3(35.0,  0.0, -40.0),
	"🏙️ Centro de la Ciudad"      : Vector3(0.0,   1.5, -60.0),
	"📦 Mensajeria y Carga"       : Vector3(45.0,  0.0,  20.0),
	"🏪 Mercado Principal"        : Vector3(12.0,  0.0,  80.0),
	"🏥 Hospital General"         : Vector3(-30.0, 0.0,  90.0),
	"🚓 Estacion de Policia"      : Vector3(30.0,  0.0, -90.0),
	"🏦 Banco Nuestra Tierra"     : Vector3(-15.0, 0.0, -70.0),
	"🏫 Academia de Conduccion"   : Vector3(60.0,  0.0, -15.0)
}

# Musica de ejemplo (con archivos reales en el proyecto)
var music_tracks: Array = [
	{"title":"Aire de Son", "artist":"Nuestra Tierra", "file":"res://recursos/Musica/Aire-de-son.mp3"},
	{"title":"Puya Vallenata", "artist":"Nuestra Tierra", "file":"res://recursos/Musica/Puya-vallenata.mp3"},
]
var current_track_idx: int = 0
var is_playing_music: bool = false
var tiene_audifonos: bool = false
var music_player: AudioStreamPlayer = null
var play_btn: Button = null
var play_btn_texture: TextureRect = null
var t_start: Label = null
var t_end: Label = null
var visualizer_bars: Array[Control] = []
var music_headphones_warning: Label = null
var music_headphones_btn: Button = null
var is_horizontal: bool = false
var is_rotating: bool = false
var original_phone_position: Vector2 = Vector2.ZERO
var original_phone_rotation: float = 0.0
var original_phone_scale: Vector2 = Vector2.ONE

# Pantalla de Carga (Splash Screen)
var splash_screen: Panel = null
# Cache UI
var ui_pie: CanvasLayer = null

# Fuente global Moderniz
var _font: FontFile = null

# ─── Estado iPad Pro Redesign (Backdrop, Dock, Control Center & Gestos) ──────
var _tablet_backdrop: ColorRect = null
var _brightness_dimmer: ColorRect = null
var _control_center: PanelContainer = null
var _cc_open: bool = false
var _cc_battery_label: Label = null
var _cc_signal_label: Label = null
var _cc_brightness_slider: HSlider = null
var _cc_muted: bool = false
var _cc_mute_btn: Button = null
var _home_clock_label: Label = null
var _home_date_label: Label = null
var _home_battery_label: Label = null
var _home_money_label: Label = null
var _home_signal_label: Label = null
var _swipe_bar_node: Panel = null
var _back_pill_btn: Button = null
var _gesture_hint_label: Label = null

# Estado de gestos táctiles / mouse
var _gesture_active: bool = false
var _gesture_type: String = "" # "home_up", "back_right", "cc_down"
var _gesture_start_pos: Vector2 = Vector2.ZERO
var _gesture_last_pos: Vector2 = Vector2.ZERO
var _gesture_start_msec: int = 0
var _gesture_base_frame_pos: Vector2 = Vector2.ZERO
var _gesture_triggered: bool = false

# ─── GPS Real integrado (GPSMapView2D + GPSManager2D) ───────────────────────
var _waze_map_view: Control = null
var _waze_gps_manager: Node = null
var _waze_route_label: Label = null
var _waze_cancel_btn: Button = null
var _waze_coords_label: Label = null
var _waze_map_name_label: Label = null

# ═════════════════════════════════════════════════════════════════════════════
#  INICIALIZACION
# ═════════════════════════════════════════════════════════════════════════════
func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("celular")
	layer = 90 # Layer 90 para estar visible por encima de HUD (80) y UIVehiculo (2)
	player = get_parent() as CharacterBody3D

	music_player = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(&"Musica") >= 0:
		music_player.bus = &"Musica"
	add_child(music_player)

	_font = load("res://recursos/fonts/Moderniz.otf") as FontFile

	_cargar_playlist_guardada()

	if player:
		gps_line = player.get_node_or_null("GPSRutaLinea")
		if not gps_line:
			var gps_script = load("res://codigo/celular/GPSRutaLinea.gd")
			gps_line = gps_script.new()
			gps_line.name = "GPSRutaLinea"
			player.add_child(gps_line)
		var main_cam = player.get("_camera") as Camera3D
		if main_cam:
			main_cam.cull_mask = main_cam.cull_mask & ~2

	_setup_ui()
	
	if minimap_camera:
		minimap_camera.cull_mask = 2
	
	call_deferred("_configurar_carreteras_minimapa")
	_update_app_visibility()

	if _font and screen_panel:
		_apply_font_recursive(screen_panel)

	if Engine.is_editor_hint():
		phone_frame.visible = mostrar_en_editor
		phone_frame.scale = Vector2.ONE
		phone_frame.modulate.a = 1.0 if mostrar_en_editor else 0.0
		_actualizar_posicion_tableta()
		_switch_app(vista_previa_app)
	else:
		is_open = false
		_ready_msec = Time.get_ticks_msec()
		phone_frame.visible = false
		phone_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		phone_frame.scale = Vector2(0.8, 0.8)
		phone_frame.modulate.a = 0.0
		if is_instance_valid(app_container_support):
			app_container_support.visible = false
			app_container_support.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_instance_valid(app_container_missions):
			app_container_missions.visible = false
			app_container_missions.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_actualizar_posicion_tableta()

	if not Engine.is_editor_hint():
		var vp = get_viewport()
		if vp and not vp.size_changed.is_connected(_on_viewport_size_changed):
			vp.size_changed.connect(_on_viewport_size_changed)

	_actualizar_ui_bateria(true)
	if not Engine.is_editor_hint():
		_load_bank_config()
		_verificar_mora_y_recordatorio_nequi(true)

func _on_viewport_size_changed() -> void:
	if is_open or Engine.is_editor_hint():
		_actualizar_posicion_tableta()

func _actualizar_ui_bateria(forzar: bool = false) -> void:
	if not is_instance_valid(status_battery_label):
		return
	var pct_int = int(battery_level)
	if not forzar and pct_int == _last_battery_pct:
		return
	_last_battery_pct = pct_int

	status_battery_label.text = str(pct_int) + "%  ▮"
	status_battery_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.95))
	if is_instance_valid(_home_battery_label):
		_home_battery_label.text = "%d%%" % pct_int
		_home_battery_label.add_theme_color_override("font_color", C_GREEN)
	if is_instance_valid(_cc_battery_label):
		_cc_battery_label.text = "Bateria · %d%%" % pct_int

func _procesar_simulacion_senal(delta: float) -> void:
	_signal_timer += delta
	if _signal_timer < _signal_change_interval:
		return
		
	_signal_timer = 0.0
	_signal_change_interval = randf_range(3.5, 7.5)

	# Simulación de cobertura móvil realista (5G prevaleciente, 4G, 3G ocasional en zonas aisladas)
	var roll = randf()
	if roll < 0.55:
		signal_type = "5G"
		signal_bars = randi_range(3, 4)
	elif roll < 0.82:
		signal_type = "4G"
		signal_bars = randi_range(2, 4)
	elif roll < 0.94:
		signal_type = "3G"
		signal_bars = randi_range(1, 3)
	elif roll < 0.98:
		signal_type = "E"
		signal_bars = 1
	else:
		signal_type = "SIN SENAL"
		signal_bars = 0

	_actualizar_ui_senal()

func _actualizar_ui_senal() -> void:
	if not is_instance_valid(status_signal_label):
		return
		
	var bar_str = ""
	match signal_bars:
		4: bar_str = "▂▄▆█"
		3: bar_str = "▂▄▆·"
		2: bar_str = "▂▄··"
		1: bar_str = "▂···"
		_: bar_str = "····"
		
	if signal_type == "SIN SENAL":
		status_signal_label.text = "Sin red"
		status_signal_label.add_theme_color_override("font_color", C_RED)
	else:
		status_signal_label.text = "%s  %s" % [signal_type, bar_str]
		if signal_type == "5G":
			status_signal_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.95))
		elif signal_type == "4G":
			status_signal_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96, 0.92))
		elif signal_type == "3G":
			status_signal_label.add_theme_color_override("font_color", C_AMBER)
		else:
			status_signal_label.add_theme_color_override("font_color", C_ORANGE)
	if is_instance_valid(_home_signal_label):
		_home_signal_label.text = ("Sin red" if signal_type == "SIN SENAL" else ("NT-" + signal_type + "  " + bar_str))
	if is_instance_valid(_cc_signal_label):
		_cc_signal_label.text = ("Sin conexión" if signal_type == "SIN SENAL" else ("Red NT-" + signal_type))

func _apply_font_recursive(node: Node, skip_scale: bool = false) -> void:
	if not _font or not node:
		return
	for child in node.get_children():
		if child is Label:
			var lbl := child as Label
			lbl.add_theme_font_override("font", _font)
		elif child is Button:
			var btn := child as Button
			btn.add_theme_font_override("font", _font)
		elif child is LineEdit:
			var le := child as LineEdit
			le.add_theme_font_override("font", _font)
		if child.get_child_count() > 0:
			_apply_font_recursive(child, skip_scale)

# ═════════════════════════════════════════════════════════════════════════════
#  CONSTRUCCION PRINCIPAL
# ═════════════════════════════════════════════════════════════════════════════
func _setup_ui() -> void:
	phone_frame = get_node_or_null("PhoneFrame") as PanelContainer
	if not phone_frame:
		return
	screen_panel = get_node_or_null("PhoneFrame/RootVBox/ScreenWrap/ScreenPanel") as Panel
	if not screen_panel:
		return
	var screen_content = get_node_or_null("PhoneFrame/RootVBox/ScreenWrap/ScreenPanel/ScreenContent") as Control
	if not screen_content:
		return

	status_time_label = get_node_or_null("PhoneFrame/RootVBox/StatusBar/HBox/TimeLabel") as Label
	status_battery_label = get_node_or_null("PhoneFrame/RootVBox/StatusBar/HBox/BatteryLabel") as Label
	status_signal_label = get_node_or_null("PhoneFrame/RootVBox/StatusBar/HBox/SignalLabel") as Label

	# ─── Backdrop difuminado detrás de la tableta (tocar afuera cierra) ──────
	_tablet_backdrop = get_node_or_null("TabletBackdrop") as ColorRect
	if not _tablet_backdrop:
		_tablet_backdrop = ColorRect.new()
		_tablet_backdrop.name = "TabletBackdrop"
		_tablet_backdrop.color = Color(0.02, 0.03, 0.05, 0.58)
		_tablet_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tablet_backdrop.visible = false
		_tablet_backdrop.modulate.a = 0.0
		_tablet_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(_tablet_backdrop)
		move_child(_tablet_backdrop, 0)

	# ─── Chasis iPad Pro (Titanio Negro Espacial, biseles finos y esquinas 36px) ──
	var frame_style = StyleBoxFlat.new()
	frame_style.bg_color                 = Color(0.035, 0.038, 0.045, 0.99)
	frame_style.border_width_left        = 2
	frame_style.border_width_top         = 2
	frame_style.border_width_right       = 2
	frame_style.border_width_bottom      = 2
	frame_style.border_color             = Color(0.78, 0.81, 0.86, 0.28)
	frame_style.corner_radius_top_left     = 36
	frame_style.corner_radius_top_right    = 36
	frame_style.corner_radius_bottom_left  = 36
	frame_style.corner_radius_bottom_right = 36
	frame_style.shadow_color             = Color(0.0, 0.0, 0.0, 0.72)
	frame_style.shadow_size              = 36
	frame_style.shadow_offset            = Vector2(0, 14)
	frame_style.content_margin_left      = 16
	frame_style.content_margin_top       = 14
	frame_style.content_margin_right     = 16
	frame_style.content_margin_bottom    = 12
	phone_frame.add_theme_stylebox_override("panel", frame_style)

	# Cámara TrueDepth sutil horizontal en el bisel superior (estilo iPad Pro M4)
	var notch_bar = get_node_or_null("PhoneFrame/RootVBox/NotchBar") as Control
	if notch_bar:
		notch_bar.visible = true
		notch_bar.custom_minimum_size = Vector2(0, 14)
		var pill = notch_bar.get_node_or_null("Pill") as Panel
		if pill:
			pill.custom_minimum_size = Vector2(10, 10)
			var cam_st = StyleBoxFlat.new()
			cam_st.bg_color = Color(0.09, 0.11, 0.16, 1.0)
			cam_st.border_width_left = 1; cam_st.border_width_top = 1
			cam_st.border_width_right = 1; cam_st.border_width_bottom = 1
			cam_st.border_color = Color(0.32, 0.38, 0.48, 0.45)
			cam_st.set_corner_radius_all(5)
			pill.add_theme_stylebox_override("panel", cam_st)

	# StatusBar minimalista estilo iPadOS
	var status_bar = get_node_or_null("PhoneFrame/RootVBox/StatusBar") as MarginContainer
	if status_bar:
		status_bar.custom_minimum_size = Vector2(0, 32)
		status_bar.add_theme_constant_override("margin_left", 24)
		status_bar.add_theme_constant_override("margin_right", 24)

	var status_signal = get_node_or_null("PhoneFrame/RootVBox/StatusBar/HBox/SignalLabel") as Label
	if status_signal:
		status_signal.text = "5G  ▂▄▆█"
		status_signal.add_theme_font_size_override("font_size", 14)
		status_signal.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.92))
	if status_time_label:
		status_time_label.add_theme_font_size_override("font_size", 15)
		status_time_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.95))
	if status_battery_label:
		status_battery_label.add_theme_font_size_override("font_size", 14)
		status_battery_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.95))

	# Pantalla Liquid Retina OLED con esquinas redondeadas limpias
	var sp_style = StyleBoxFlat.new()
	sp_style.bg_color                 = Color(0.045, 0.052, 0.068, 1.0)
	sp_style.border_width_left        = 1
	sp_style.border_width_top         = 1
	sp_style.border_width_right       = 1
	sp_style.border_width_bottom      = 1
	sp_style.border_color             = Color(0.78, 0.81, 0.85, 0.14)
	sp_style.corner_radius_top_left     = 24
	sp_style.corner_radius_top_right    = 24
	sp_style.corner_radius_bottom_left  = 24
	sp_style.corner_radius_bottom_right = 24
	screen_panel.add_theme_stylebox_override("panel", sp_style)
	screen_panel.clip_contents = true

	app_container_home = screen_content.get_node_or_null("AppHome")
	app_container_waze = screen_content.get_node_or_null("AppWaze")
	app_container_settings = screen_content.get_node_or_null("AppSettings")
	app_container_bank = screen_content.get_node_or_null("AppBank")
	app_container_music = screen_content.get_node_or_null("AppMusic")
	app_container_garage = screen_content.get_node_or_null("AppGarage")
	app_container_jobs = screen_content.get_node_or_null("AppJobs")

	# Cargar e instanciar dinámicamente la app de Misiones en pantalla completa (directamente en el root de CelularUI)
	var misiones_scene = load("res://interfaz/celular/sistema/MisionesUI.tscn")
	if misiones_scene:
		app_container_missions = misiones_scene.instantiate()
		add_child(app_container_missions)
		app_container_missions.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		app_container_missions.visible = false
		app_container_missions.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if app_container_missions.has_signal("volver_pressed"):
			app_container_missions.connect("volver_pressed", func(): _switch_app("home"))

	# Cargar e instanciar dinámicamente la app de Soporte Técnico dentro de screen_content
	var soporte_scene = load("res://interfaz/soporte/SoporteUI.tscn")
	if soporte_scene:
		app_container_support = soporte_scene.instantiate()
		app_container_support.visible = false
		app_container_support.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_content.add_child(app_container_support)
		app_container_support.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if app_container_support.has_signal("volver_pressed"):
			app_container_support.connect("volver_pressed", func(): _switch_app("home"))
		if app_container_support.has_signal("mensaje_soporte_recibido"):
			app_container_support.connect("mensaje_soporte_recibido", _on_mensaje_soporte_recibido)

	app_container_fletes = screen_content.get_node_or_null("AppFletes") as Control
	if not app_container_fletes:
		app_container_fletes = Control.new()
		app_container_fletes.name = "AppFletes"
		app_container_fletes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		app_container_fletes.visible = false
		screen_content.add_child(app_container_fletes)

	var dron_script = load("res://interfaz/celular/aplicaciones/DronAppUI.gd")
	if dron_script:
		app_container_drone = dron_script.new()
		app_container_drone.name = "AppDrone"
		app_container_drone.visible = false
		app_container_drone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_content.add_child(app_container_drone)
		app_container_drone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if app_container_drone.has_signal("volver_pressed"):
			app_container_drone.connect("volver_pressed", func(): _switch_app("home"))
		if app_container_drone.has_signal("despegar_solicitado"):
			app_container_drone.connect("despegar_solicitado", _lanzar_dron_desde_tableta)

	var galeria_script = load("res://interfaz/celular/aplicaciones/GaleriaAppUI.gd")
	if galeria_script:
		app_container_gallery = galeria_script.new()
		app_container_gallery.name = "AppGallery"
		app_container_gallery.visible = false
		app_container_gallery.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_content.add_child(app_container_gallery)
		app_container_gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if app_container_gallery.has_signal("volver_pressed"):
			app_container_gallery.connect("volver_pressed", func(): _switch_app("home"))

	var videos_script = load("res://interfaz/celular/aplicaciones/VideosAppUI.gd")
	if videos_script:
		app_container_videos = videos_script.new()
		app_container_videos.name = "AppVideos"
		app_container_videos.visible = false
		app_container_videos.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_content.add_child(app_container_videos)
		app_container_videos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if app_container_videos.has_signal("volver_pressed"):
			app_container_videos.connect("volver_pressed", func(): _switch_app("home"))

	_setup_app_home(screen_content)
	_setup_app_waze(screen_content)
	_setup_app_settings(screen_content)
	_setup_app_bank(screen_content)
	_setup_app_fletes(screen_content)
	_setup_app_music(screen_content)
	_setup_app_garage(screen_content)
	_setup_app_jobs(screen_content)

	var nav = get_node_or_null("PhoneFrame/RootVBox/NavBar") as HBoxContainer
	if nav:
		nav.visible = false
		nav.custom_minimum_size = Vector2(0, 0)

	# ─── Barra Home Indicator estilo iPadOS (gesto deslizar arriba / clic) ───
	var swipe_row = get_node_or_null("PhoneFrame/RootVBox/SwipeRow") as Control
	if swipe_row:
		swipe_row.custom_minimum_size = Vector2(0, 32)
		swipe_row.mouse_filter = Control.MOUSE_FILTER_STOP
	var swipe_bar = get_node_or_null("PhoneFrame/RootVBox/SwipeRow/SwipeBar") as Panel
	if swipe_bar:
		_swipe_bar_node = swipe_bar
		swipe_bar.custom_minimum_size = Vector2(220, 6)
		swipe_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw_style = StyleBoxFlat.new()
		sw_style.bg_color                  = Color(0.92, 0.94, 0.98, 0.52)
		sw_style.corner_radius_top_left     = 3
		sw_style.corner_radius_top_right    = 3
		sw_style.corner_radius_bottom_left  = 3
		sw_style.corner_radius_bottom_right = 3
		swipe_bar.add_theme_stylebox_override("panel", sw_style)

	# Overlay de brillo ajustable desde el Centro de Control
	_brightness_dimmer = screen_panel.get_node_or_null("BrightnessDimmer") as ColorRect
	if not _brightness_dimmer:
		_brightness_dimmer = ColorRect.new()
		_brightness_dimmer.name = "BrightnessDimmer"
		_brightness_dimmer.color = Color(0.0, 0.0, 0.0, 0.0)
		_brightness_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_brightness_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_brightness_dimmer.z_index = 90
		screen_panel.add_child(_brightness_dimmer)

	# Pill contextual de "Atras" flotante en esquina inferior izquierda (legible en móvil)
	_back_pill_btn = screen_panel.get_node_or_null("BackPillBtn") as Button
	if not _back_pill_btn:
		_back_pill_btn = Button.new()
		_back_pill_btn.name = "BackPillBtn"
		_back_pill_btn.text = "‹  Atras"
		_back_pill_btn.custom_minimum_size = Vector2(180, 56)
		_back_pill_btn.anchor_left = 0.0
		_back_pill_btn.anchor_top = 1.0
		_back_pill_btn.anchor_right = 0.0
		_back_pill_btn.anchor_bottom = 1.0
		_back_pill_btn.offset_left = 20.0
		_back_pill_btn.offset_top = -74.0
		_back_pill_btn.offset_right = 200.0
		_back_pill_btn.offset_bottom = -18.0
		_back_pill_btn.visible = false
		_back_pill_btn.z_index = 40
		if _font:
			_back_pill_btn.add_theme_font_override("font", _font)
		_back_pill_btn.add_theme_font_size_override("font_size", 22)
		_back_pill_btn.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.95))
		var bp_st = StyleBoxFlat.new()
		bp_st.bg_color = Color(0.08, 0.09, 0.12, 0.88)
		bp_st.set_border_width_all(1)
		bp_st.border_color = Color(0.82, 0.85, 0.90, 0.28)
		bp_st.set_corner_radius_all(28)
		bp_st.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
		bp_st.shadow_size = 8
		var bp_hover = bp_st.duplicate() as StyleBoxFlat
		bp_hover.bg_color = Color(0.16, 0.18, 0.22, 0.92)
		bp_hover.border_color = C_AMBER
		_back_pill_btn.add_theme_stylebox_override("normal", bp_st)
		_back_pill_btn.add_theme_stylebox_override("hover", bp_hover)
		_back_pill_btn.add_theme_stylebox_override("pressed", bp_hover)
		_back_pill_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_back_pill_btn.pressed.connect(_on_tablet_back_pressed)
		screen_panel.add_child(_back_pill_btn)

	# Indicador sutil flotante para feedback de gestos (ej. "Inicio", "Atrás", "Cerrar")
	_gesture_hint_label = screen_panel.get_node_or_null("GestureHint") as Label
	if not _gesture_hint_label:
		_gesture_hint_label = Label.new()
		_gesture_hint_label.name = "GestureHint"
		_gesture_hint_label.text = ""
		_gesture_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gesture_hint_label.anchor_left = 0.5
		_gesture_hint_label.anchor_right = 0.5
		_gesture_hint_label.anchor_top = 1.0
		_gesture_hint_label.anchor_bottom = 1.0
		_gesture_hint_label.offset_left = -120.0
		_gesture_hint_label.offset_right = 120.0
		_gesture_hint_label.offset_top = -52.0
		_gesture_hint_label.offset_bottom = -20.0
		_gesture_hint_label.modulate.a = 0.0
		_gesture_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gesture_hint_label.z_index = 95
		if _font:
			_gesture_hint_label.add_theme_font_override("font", _font)
		_gesture_hint_label.add_theme_font_size_override("font_size", 14)
		_gesture_hint_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.92))
		screen_panel.add_child(_gesture_hint_label)

	_setup_control_center(screen_panel)
	_setup_hud_button()

func _configure_nav_bar(bar: HBoxContainer) -> void:
	bar.custom_minimum_size = Vector2(0, 96)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 40)
	for child in bar.get_children():
		child.queue_free()

	var back_btn = _make_nav_btn("◀   REGRESAR", "_back", C_ACCENT)
	back_btn.pressed.connect(_on_tablet_back_pressed)
	bar.add_child(back_btn)

	var home_btn = _make_nav_btn("⌂   INICIO", "home", C_ORANGE)
	bar.add_child(home_btn)

func _make_nav_btn(text_label: String, app: String, _accent_color: Color) -> Button:
	var btn = Button.new()
	btn.text = text_label
	btn.custom_minimum_size = Vector2(360, 74)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pivot_offset = Vector2(180, 37)
	
	if _font:
		btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", Color(0.90, 0.92, 0.95, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", C_AMBER)
	
	var n_st = StyleBoxFlat.new()
	n_st.bg_color = Color(0.08, 0.09, 0.11, 0.85)
	n_st.border_width_left   = 1; n_st.border_width_top    = 1
	n_st.border_width_right  = 1; n_st.border_width_bottom = 1
	n_st.border_color        = Color(0.78, 0.81, 0.85, 0.22)
	n_st.corner_radius_top_left     = 8; n_st.corner_radius_top_right    = 8
	n_st.corner_radius_bottom_left  = 8; n_st.corner_radius_bottom_right = 8
	n_st.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	n_st.shadow_size  = 6
	n_st.shadow_offset = Vector2(0, 2)

	var h_st = n_st.duplicate() as StyleBoxFlat
	h_st.bg_color     = Color(0.14, 0.16, 0.19, 0.92)
	h_st.border_color = Color(0.85, 0.88, 0.92, 0.45)
	h_st.shadow_size  = 8

	var p_st = n_st.duplicate() as StyleBoxFlat
	p_st.bg_color            = Color(0.18, 0.20, 0.24, 0.95)
	p_st.border_width_bottom = 2
	p_st.border_color        = C_AMBER

	btn.add_theme_stylebox_override("normal", n_st)
	btn.add_theme_stylebox_override("hover", h_st)
	btn.add_theme_stylebox_override("pressed", p_st)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	if app != "_back" and app != "_close":
		btn.pressed.connect(func(): _switch_app(app))

	btn.mouse_entered.connect(func():
		var tw = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		var tw = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	return btn

func _setup_hud_button() -> void:
	open_button = get_node_or_null("OpenButton") as Button
	if not is_instance_valid(open_button):
		open_button = Button.new()
		open_button.name = "OpenButton"
		open_button.custom_minimum_size = Vector2(190, 64)
		open_button.anchors_preset = Control.PRESET_TOP_RIGHT
		open_button.anchor_left = 1.0
		open_button.anchor_right = 1.0
		open_button.offset_left = -215.0
		open_button.offset_top = 20.0
		open_button.offset_right = -25.0
		open_button.offset_bottom = 84.0
		open_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		add_child(open_button)

	open_button.custom_minimum_size = Vector2(190, 64)
	open_button.pivot_offset = Vector2(95, 32)
	open_button.visible = true
	open_button.z_index = 50
	
	if _font:
		open_button.add_theme_font_override("font", _font)
	open_button.add_theme_font_size_override("font_size", 16)
	open_button.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	open_button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))

	_actualizar_estilo_hud_boton(false)

	open_button.mouse_filter = Control.MOUSE_FILTER_STOP
	open_button.focus_mode = Control.FOCUS_NONE
	
	for conn in open_button.pressed.get_connections():
		open_button.pressed.disconnect(conn["callable"])
	open_button.pressed.connect(func(): toggle_phone())

	open_button.mouse_entered.connect(func():
		var tw = open_button.create_tween().set_parallel(true)
		tw.tween_property(open_button, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	open_button.mouse_exited.connect(func():
		var tw = open_button.create_tween().set_parallel(true)
		tw.tween_property(open_button, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)

	# Badge indicador "ESC" al lado del botón TABLETA (solo visible en Modo PC)
	var badge_esc := get_node_or_null("BadgeEscTabletaPC") as Button
	if not is_instance_valid(badge_esc):
		badge_esc = Button.new()
		badge_esc.name = "BadgeEscTabletaPC"
		badge_esc.text = "ESC"
		badge_esc.focus_mode = Control.FOCUS_NONE
		badge_esc.mouse_filter = Control.MOUSE_FILTER_STOP
		badge_esc.z_index = 50
		badge_esc.anchors_preset = Control.PRESET_TOP_RIGHT
		badge_esc.anchor_left = 1.0
		badge_esc.anchor_right = 1.0
		badge_esc.offset_left = -150.0
		badge_esc.offset_right = -90.0
		badge_esc.offset_top = 88.0
		badge_esc.offset_bottom = 116.0
		badge_esc.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		if _font:
			badge_esc.add_theme_font_override("font", _font)
		badge_esc.add_theme_font_size_override("font_size", 12)
		badge_esc.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.98))
		badge_esc.add_theme_color_override("font_hover_color", Color(1.0, 0.85, 0.45, 1.0))
		var sb_esc := StyleBoxFlat.new()
		sb_esc.bg_color = Color(0.06, 0.07, 0.08, 0.90)
		sb_esc.border_color = Color(0.88, 0.68, 0.28, 0.80)
		sb_esc.set_border_width_all(1)
		sb_esc.border_width_bottom = 2
		sb_esc.set_corner_radius_all(8)
		sb_esc.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
		sb_esc.shadow_size = 4
		badge_esc.add_theme_stylebox_override("normal", sb_esc)
		var sb_esc_h := sb_esc.duplicate() as StyleBoxFlat
		sb_esc_h.bg_color = Color(0.14, 0.13, 0.10, 0.95)
		sb_esc_h.border_color = Color(0.95, 0.78, 0.36, 0.98)
		badge_esc.add_theme_stylebox_override("hover", sb_esc_h)
		badge_esc.add_theme_stylebox_override("pressed", sb_esc_h)
		badge_esc.pressed.connect(func(): toggle_phone())
		add_child(badge_esc)

	var sm_pc := get_node_or_null("/root/SettingsManager")
	if sm_pc:
		if sm_pc.has_signal("modo_pc_cambiado") and not sm_pc.modo_pc_cambiado.is_connected(aplicar_modo_pc):
			sm_pc.modo_pc_cambiado.connect(aplicar_modo_pc)
		aplicar_modo_pc(bool(sm_pc.get("modo_pc")))
	else:
		badge_esc.visible = false

func aplicar_modo_pc(activo: bool) -> void:
	var badge_esc := get_node_or_null("BadgeEscTabletaPC") as Control
	if is_instance_valid(badge_esc):
		badge_esc.visible = activo and is_instance_valid(open_button) and open_button.visible

func _actualizar_estilo_hud_boton(abierto: bool) -> void:
	if not is_instance_valid(open_button):
		return
		
	if not abierto:
		if _soporte_unread_count > 0:
			open_button.text = "💬  MENSAJE (" + str(_soporte_unread_count) + ")"
		else:
			open_button.text = "📟  TABLETA"
	else:
		open_button.text = "✕  CERRAR"
	
	var n = StyleBoxFlat.new()
	n.content_margin_left = 10.0; n.content_margin_top = 6.0
	n.content_margin_right = 12.0; n.content_margin_bottom = 6.0
	n.corner_radius_top_left = 8; n.corner_radius_top_right = 8
	n.corner_radius_bottom_left = 8; n.corner_radius_bottom_right = 8
	n.shadow_color = Color(0, 0, 0, 0.40)
	n.shadow_size = 6
	n.shadow_offset = Vector2(0, 2)
	
	if not abierto:
		n.bg_color = Color(0.08, 0.09, 0.11, 0.85)
		n.border_width_left = 1; n.border_width_top = 1
		n.border_width_right = 1; n.border_width_bottom = 1
		n.border_color = Color(0.78, 0.81, 0.85, 0.25)
	else:
		n.bg_color = Color(0.24, 0.11, 0.11, 0.94)
		n.border_width_left = 1; n.border_width_top = 1
		n.border_width_right = 1; n.border_width_bottom = 2
		n.border_color = Color(0.78, 0.28, 0.26, 0.92)

	var h = n.duplicate() as StyleBoxFlat
	if not abierto:
		h.bg_color = Color(0.14, 0.16, 0.19, 0.92)
		h.border_color = Color(0.85, 0.88, 0.92, 0.45)
		h.shadow_size = 8
	else:
		h.bg_color = Color(0.30, 0.13, 0.13, 0.95)

	open_button.add_theme_stylebox_override("normal",  n)
	open_button.add_theme_stylebox_override("hover",   h)
	open_button.add_theme_stylebox_override("pressed", n)
	open_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	
	_actualizar_notificaciones_soporte()

func _on_mensaje_soporte_recibido(autor: String, _mensaje: String) -> void:
	if not is_open or current_app != "soporte":
		_soporte_unread_count += 1
		_actualizar_notificaciones_soporte()
		print("[CelularUI] Mensaje nuevo de soporte de ", autor, " (No leídos: ", _soporte_unread_count, ")")

func _actualizar_notificaciones_soporte() -> void:
	if not is_instance_valid(open_button):
		return

	if _soporte_unread_count > 0:
		if not is_open:
			open_button.text = "💬  MENSAJE (" + str(_soporte_unread_count) + ")"
			_iniciar_titileo_boton_tableta()
		else:
			_detener_titileo_boton_tableta()

		if not is_instance_valid(_hud_open_button_badge):
			_hud_open_button_badge = PanelContainer.new()
			_hud_open_button_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_hud_open_button_badge.custom_minimum_size = Vector2(30, 30)
			var b_st = StyleBoxFlat.new()
			b_st.bg_color = Color(1.0, 0.15, 0.22, 1.0)
			b_st.border_width_left = 2; b_st.border_width_top = 2
			b_st.border_width_right = 2; b_st.border_width_bottom = 2
			b_st.border_color = Color.WHITE
			for c in ["top_left", "top_right", "bottom_left", "bottom_right"]:
				b_st.set("corner_radius_" + c, 15)
			b_st.shadow_color = Color(1.0, 0.1, 0.1, 0.6)
			b_st.shadow_size = 10
			_hud_open_button_badge.add_theme_stylebox_override("panel", b_st)

			var b_lbl = Label.new()
			b_lbl.name = "CountLabel"
			b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b_lbl.add_theme_font_size_override("font_size", 16)
			b_lbl.add_theme_color_override("font_color", Color.WHITE)
			_hud_open_button_badge.add_child(b_lbl)

			open_button.add_child(_hud_open_button_badge)
			_hud_open_button_badge.position = Vector2(open_button.custom_minimum_size.x - 20, -10)

		var lbl = _hud_open_button_badge.get_node_or_null("CountLabel") as Label
		if lbl:
			lbl.text = str(_soporte_unread_count)
		_hud_open_button_badge.visible = not is_open
	else:
		if is_instance_valid(_hud_open_button_badge):
			_hud_open_button_badge.visible = false
		_detener_titileo_boton_tableta()
		if not is_open:
			open_button.text = "📟  TABLETA"

	# Actualizar badge en la app de soporte dentro del home
	if is_instance_valid(_home_soporte_badge):
		_home_soporte_badge.visible = (_soporte_unread_count > 0)
		var h_lbl = _home_soporte_badge.get_node_or_null("CountLabel") as Label
		if h_lbl:
			h_lbl.text = str(_soporte_unread_count)

func _iniciar_titileo_boton_tableta() -> void:
	if _hud_blink_tween and _hud_blink_tween.is_valid():
		return
	if not is_instance_valid(open_button):
		return
	_hud_blink_tween = create_tween().set_loops()
	_hud_blink_tween.tween_property(open_button, "modulate", Color(2.0, 0.35, 0.25, 1.0), 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_hud_blink_tween.tween_property(open_button, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _detener_titileo_boton_tableta() -> void:
	if _hud_blink_tween:
		_hud_blink_tween.kill()
		_hud_blink_tween = null
	if is_instance_valid(open_button):
		open_button.modulate = Color(1.0, 1.0, 1.0, 1.0)

# ═════════════════════════════════════════════════════════════════════════════
#  APP: HOME SCREEN  (iPadOS Pro Dark Glass + Widgets + Floating Dock)
# ═════════════════════════════════════════════════════════════════════════════
func _setup_app_home(_parent: Control) -> void:
	var wallpaper_rect = app_container_home.get_node_or_null("WallpaperRect") as TextureRect
	if not wallpaper_rect:
		wallpaper_rect = TextureRect.new()
		wallpaper_rect.name = "WallpaperRect"
		app_container_home.add_child(wallpaper_rect)
		app_container_home.move_child(wallpaper_rect, 0)
	
	wallpaper_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wallpaper_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wallpaper_rect.stretch_mode = TextureRect.STRETCH_SCALE
	wallpaper_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Wallpaper abstracto estilo iPad Pro Titanium & Amber
	var grad = Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.05, 0.065, 0.095, 1.0),
		Color(0.09, 0.085, 0.115, 1.0),
		Color(0.035, 0.045, 0.070, 1.0)
	])
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var grad_tex = GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2(0.0, 0.0)
	grad_tex.fill_to = Vector2(1.0, 1.0)
	wallpaper_rect.texture = grad_tex

	# Orbe ambiental cálido (ámbar difuso)
	var orb1 = app_container_home.get_node_or_null("AmbientOrbAmber") as TextureRect
	if not orb1:
		orb1 = TextureRect.new()
		orb1.name = "AmbientOrbAmber"
		orb1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orb1.stretch_mode = TextureRect.STRETCH_SCALE
		var g1 = Gradient.new()
		g1.colors = PackedColorArray([Color(0.88, 0.62, 0.22, 0.22), Color(0.88, 0.62, 0.22, 0.0)])
		var gt1 = GradientTexture2D.new()
		gt1.fill = GradientTexture2D.FILL_RADIAL
		gt1.fill_from = Vector2(0.5, 0.5)
		gt1.fill_to = Vector2(0.5, 0.0)
		gt1.gradient = g1
		orb1.texture = gt1
		app_container_home.add_child(orb1)
		app_container_home.move_child(orb1, 1)
	orb1.anchor_left = 0.52; orb1.anchor_right = 1.08
	orb1.anchor_top = -0.18; orb1.anchor_bottom = 0.72
	orb1.offset_left = 0; orb1.offset_right = 0; orb1.offset_top = 0; orb1.offset_bottom = 0

	# Orbe ambiental frío (cian/titanio difuso)
	var orb2 = app_container_home.get_node_or_null("AmbientOrbCool") as TextureRect
	if not orb2:
		orb2 = TextureRect.new()
		orb2.name = "AmbientOrbCool"
		orb2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orb2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		orb2.stretch_mode = TextureRect.STRETCH_SCALE
		var g2 = Gradient.new()
		g2.colors = PackedColorArray([Color(0.20, 0.54, 0.92, 0.20), Color(0.20, 0.54, 0.92, 0.0)])
		var gt2 = GradientTexture2D.new()
		gt2.fill = GradientTexture2D.FILL_RADIAL
		gt2.fill_from = Vector2(0.5, 0.5)
		gt2.fill_to = Vector2(0.5, 0.0)
		gt2.gradient = g2
		orb2.texture = gt2
		app_container_home.add_child(orb2)
		app_container_home.move_child(orb2, 2)
	orb2.anchor_left = -0.12; orb2.anchor_right = 0.50
	orb2.anchor_top = 0.30; orb2.anchor_bottom = 1.15
	orb2.offset_left = 0; orb2.offset_right = 0; orb2.offset_top = 0; orb2.offset_bottom = 0

	var root = app_container_home.get_node_or_null("RootVBox") as VBoxContainer
	if not root:
		return

	# ─── Cabecera tipo Widgets iPadOS ─────────────────────────────────────────
	var header = root.get_node_or_null("Header") as MarginContainer
	if header:
		header.visible = true
		header.add_theme_constant_override("margin_left", 42)
		header.add_theme_constant_override("margin_right", 42)
		header.add_theme_constant_override("margin_top", 12)
		header.add_theme_constant_override("margin_bottom", 4)
		for child in header.get_children():
			child.queue_free()

		var whbox = HBoxContainer.new()
		whbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		whbox.add_theme_constant_override("separation", 22)
		header.add_child(whbox)

		# Widget Izquierdo: Reloj grande + Fecha + Saludo
		var clock_card = PanelContainer.new()
		clock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clock_card.custom_minimum_size = Vector2(0, 94)
		var w_st = StyleBoxFlat.new()
		w_st.bg_color = Color(0.08, 0.095, 0.125, 0.62)
		w_st.set_border_width_all(1)
		w_st.border_color = Color(0.84, 0.88, 0.94, 0.16)
		w_st.set_corner_radius_all(24)
		w_st.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
		w_st.shadow_size = 14
		w_st.set_content_margin_all(12)
		w_st.content_margin_left = 24
		w_st.content_margin_right = 24
		clock_card.add_theme_stylebox_override("panel", w_st)
		whbox.add_child(clock_card)

		var cvbox = VBoxContainer.new()
		cvbox.alignment = BoxContainer.ALIGNMENT_CENTER
		cvbox.add_theme_constant_override("separation", 2)
		clock_card.add_child(cvbox)

		var now = Time.get_time_dict_from_system()
		var chbox = HBoxContainer.new()
		chbox.add_theme_constant_override("separation", 18)
		cvbox.add_child(chbox)

		_home_clock_label = Label.new()
		_home_clock_label.text = "%02d:%02d" % [now.hour, now.minute]
		_home_clock_label.add_theme_font_size_override("font_size", 46)
		_home_clock_label.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 0.98))
		if _font:
			_home_clock_label.add_theme_font_override("font", _font)
		chbox.add_child(_home_clock_label)

		var meta_vbox = VBoxContainer.new()
		meta_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		meta_vbox.add_theme_constant_override("separation", 2)
		chbox.add_child(meta_vbox)

		var greet_lbl = Label.new()
		greet_lbl.text = "Bienvenido, Conductor"
		greet_lbl.add_theme_font_size_override("font_size", 20)
		greet_lbl.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98, 0.95))
		meta_vbox.add_child(greet_lbl)

		_home_date_label = Label.new()
		_home_date_label.text = "iPad Pro · NT-OS 2.0"
		_home_date_label.add_theme_font_size_override("font_size", 14)
		_home_date_label.add_theme_color_override("font_color", C_AMBER)
		meta_vbox.add_child(_home_date_label)

		# Widget Derecho: Telemetría rápida (Saldo, Red, Batería + botón Centro de Control)
		var stat_card = PanelContainer.new()
		stat_card.custom_minimum_size = Vector2(360, 94)
		stat_card.add_theme_stylebox_override("panel", w_st.duplicate())
		whbox.add_child(stat_card)

		var svbox = VBoxContainer.new()
		svbox.alignment = BoxContainer.ALIGNMENT_CENTER
		svbox.add_theme_constant_override("separation", 6)
		stat_card.add_child(svbox)

		var top_stat = HBoxContainer.new()
		top_stat.add_theme_constant_override("separation", 12)
		svbox.add_child(top_stat)

		_home_signal_label = Label.new()
		_home_signal_label.text = "NT-" + signal_type
		_home_signal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_home_signal_label.add_theme_font_size_override("font_size", 14)
		_home_signal_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90, 0.88))
		top_stat.add_child(_home_signal_label)

		_home_battery_label = Label.new()
		_home_battery_label.text = ("%d%%" % int(battery_level))
		_home_battery_label.add_theme_font_size_override("font_size", 14)
		_home_battery_label.add_theme_color_override("font_color", C_GREEN)
		top_stat.add_child(_home_battery_label)

		_home_money_label = Label.new()
		var dinero_actual := int(DatosUsuario.dinero) if (not Engine.is_editor_hint() and DatosUsuario) else _obtener_dinero_jugador()
		_home_money_label.text = _formatear_pesos_colombianos(dinero_actual)
		_home_money_label.add_theme_font_size_override("font_size", 28)
		_home_money_label.add_theme_color_override("font_color", C_AMBER)
		if _font:
			_home_money_label.add_theme_font_override("font", _font)
		svbox.add_child(_home_money_label)

		var cc_btn = Button.new()
		cc_btn.text = "⊞  Centro de Control"
		cc_btn.custom_minimum_size = Vector2(0, 26)
		cc_btn.flat = true
		cc_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cc_btn.add_theme_font_size_override("font_size", 13)
		cc_btn.add_theme_color_override("font_color", Color(0.78, 0.84, 0.92, 0.82))
		cc_btn.add_theme_color_override("font_hover_color", C_AMBER)
		cc_btn.pressed.connect(func(): _toggle_control_center())
		svbox.add_child(cc_btn)

	var sep = root.get_node_or_null("Sep") as Control
	if sep: sep.custom_minimum_size = Vector2(0, 4)
	
	var grid_margin = root.get_node_or_null("GridMargin") as MarginContainer
	var grid = root.find_child("Grid", true, false) as GridContainer
	if grid_margin:
		grid_margin.add_theme_constant_override("margin_left", 42)
		grid_margin.add_theme_constant_override("margin_right", 42)
		grid_margin.add_theme_constant_override("margin_top", 10)
		grid_margin.add_theme_constant_override("margin_bottom", 14)
	if grid_margin and grid and grid.get_parent() == grid_margin:
		var grid_scroll = ScrollContainer.new()
		grid_scroll.name = "GridScroll"
		grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		grid_margin.remove_child(grid)
		grid_margin.add_child(grid_scroll)
		grid_scroll.add_child(grid)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if grid:
		grid.columns = home_grid_columns
		grid.add_theme_constant_override("h_separation", home_grid_h_separation)
		grid.add_theme_constant_override("v_separation", home_grid_v_separation)

	for child in grid.get_children():
		child.queue_free()

	# Todas las apps usan nuestro set cohesivo de iconos vectoriales SVG estilo iPad Pro
	var apps = [
		["res://recursos/iconos app/app_mapa.svg",     "GPS Waze",  C_ACCENT,                func(): _switch_app("waze")],
		["res://recursos/iconos app/app_banco.svg",    "Banco",     Color(0.08, 0.68, 0.45), func(): _switch_app("bank")],
		["res://recursos/iconos app/app_fletes.svg",   "Fletes NT", Color(0.18, 0.52, 0.96), func(): _switch_app("fletes")],
		["res://recursos/iconos app/app_misiones.svg", "Misiones",  C_AMBER,                 func(): _switch_app("missions")],
		["res://recursos/iconos app/app_garaje.svg",   "Garage",    C_ORANGE,                func(): _switch_app("garage")],
		["res://recursos/iconos app/app_musica.svg",   "Musica",    C_ACCENT2,               func(): _switch_app("music")],
		["res://recursos/iconos app/app_dron.svg",     "Dron Cine", C_AMBER,                 func(): _switch_app("drone")],
		["res://recursos/iconos app/app_galeria.svg",  "Galeria",   C_GREEN,                 func(): _switch_app("gallery")],
		["res://recursos/iconos app/app_soporte.svg",  "Soporte",   Color(1.0, 0.45, 0.0),   func(): _switch_app("soporte")],
		["res://recursos/iconos app/app_ajustes.svg",  "Ajustes",   Color(0.45, 0.50, 0.58), func(): _switch_app("settings")],
		["res://recursos/iconos app/app_videos.svg",   "Play NT",   C_AMBER,                 func(): _switch_app("videos")],
		["res://recursos/iconos app/app_spawn.svg",    "Al Spawn",  C_GREEN,                 func(): _volver_al_spawn_rapido()],
	]
	for app_data in apps:
		grid.add_child(_create_app_icon(app_data[0], app_data[1], app_data[2], app_data[3], false))

	# ─── Dock oculto (las 11 apps viven en la cuadrícula principal grande) ──
	var dock_margin = root.get_node_or_null("DockMargin") as MarginContainer
	if dock_margin:
		dock_margin.visible = false
		dock_margin.custom_minimum_size = Vector2(0, 0)

func _save_game() -> void:
	if player and player.has_method("guardar_progreso_conductor"):
		player.guardar_progreso_conductor()

func _create_app_icon(icon: String, title: String, _color: Color, action: Callable, is_dock: bool = false) -> Button:
	var btn = Button.new()
	btn.flat = true
	btn.tooltip_text = title
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if is_dock else Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	var sz: float = 72.0 if is_dock else home_icon_size
	var icon_w: float = sz + (10.0 if is_dock else 40.0)
	var icon_h: float = sz + (6.0 if is_dock else 34.0)
	btn.custom_minimum_size = Vector2(icon_w, icon_h)
	btn.pivot_offset = Vector2(icon_w, icon_h) / 2.0

	var empty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("focus", empty)
	btn.pressed.connect(action)

	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6 if not is_dock else 0)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vbox)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var holder = Panel.new()
	holder.custom_minimum_size = Vector2(sz, sz)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var is_full_squircle_svg: bool = icon.ends_with(".svg") and not icon.ends_with("app_dron.svg") and not icon.ends_with("app_galeria.svg")
	
	var h_st = StyleBoxFlat.new()
	if is_full_squircle_svg:
		h_st.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		h_st.set_border_width_all(0)
	else:
		h_st.bg_color = Color(0.06, 0.075, 0.10, 0.86)
		h_st.border_width_left = 1; h_st.border_width_top = 1
		h_st.border_width_right = 1; h_st.border_width_bottom = 2
		h_st.border_color = Color(0.84, 0.88, 0.94, 0.22)
	var rad: int = int(round(sz * 0.22))
	for c in ["top_left","top_right","bottom_left","bottom_right"]:
		h_st.set("corner_radius_" + c, rad)
	h_st.shadow_color = Color(0.0, 0.0, 0.0, 0.35 if is_full_squircle_svg else 0.45)
	h_st.shadow_size = 10 if not is_dock else 6
	h_st.shadow_offset = Vector2(0, 4)
	holder.add_theme_stylebox_override("panel", h_st)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(holder)

	if icon.begins_with("res://"):
		var rect = TextureRect.new()
		rect.texture = load(icon) as Texture2D
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(rect)
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var pad: float = 0.0 if is_full_squircle_svg else 8.0
		rect.offset_left = pad; rect.offset_top = pad
		rect.offset_right = -pad; rect.offset_bottom = -pad
	else:
		var emoji_lbl = Label.new()
		emoji_lbl.text = icon
		emoji_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		emoji_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		emoji_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(emoji_lbl)
		emoji_lbl.add_theme_font_size_override("font_size", int(sz * 0.48))
		emoji_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if not is_dock:
		var lbl = Label.new()
		lbl.text = title
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99, 0.95))
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _font:
			lbl.add_theme_font_override("font", _font)
		vbox.add_child(lbl)

	if title == "Soporte" and not is_dock:
		_home_soporte_badge = PanelContainer.new()
		_home_soporte_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_home_soporte_badge.custom_minimum_size = Vector2(32, 32)
		var badge_st = StyleBoxFlat.new()
		badge_st.bg_color = Color(1.0, 0.22, 0.25, 1.0)
		badge_st.border_width_left = 2; badge_st.border_width_top = 2
		badge_st.border_width_right = 2; badge_st.border_width_bottom = 2
		badge_st.border_color = Color.WHITE
		for c in ["top_left", "top_right", "bottom_left", "bottom_right"]:
			badge_st.set("corner_radius_" + c, 16)
		badge_st.shadow_color = Color(1.0, 0.15, 0.15, 0.55)
		badge_st.shadow_size = 8
		_home_soporte_badge.add_theme_stylebox_override("panel", badge_st)
		
		var b_lbl = Label.new()
		b_lbl.name = "CountLabel"
		b_lbl.text = str(_soporte_unread_count)
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b_lbl.add_theme_font_size_override("font_size", 16)
		b_lbl.add_theme_color_override("font_color", Color.WHITE)
		_home_soporte_badge.add_child(b_lbl)

		holder.add_child(_home_soporte_badge)
		_home_soporte_badge.position = Vector2(sz - 22, -8)
		_home_soporte_badge.visible = (_soporte_unread_count > 0)

	btn.mouse_entered.connect(func():
		var tw = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.09, 1.09), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		var tw = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.button_down.connect(func():
		var tw = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.90, 0.90), 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func():
		var tw = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)

	return btn

# ═════════════════════════════════════════════════════════════════════════════
#  CENTRO DE CONTROL ESTILO iPadOS (Deslizar abajo desde arriba-derecha)
# ═════════════════════════════════════════════════════════════════════════════
func _setup_control_center(parent_screen: Control) -> void:
	if is_instance_valid(_control_center):
		return
	_control_center = PanelContainer.new()
	_control_center.name = "ControlCenterOverlay"
	_control_center.visible = false
	_control_center.modulate.a = 0.0
	_control_center.z_index = 92
	_control_center.anchor_left = 1.0
	_control_center.anchor_right = 1.0
	_control_center.anchor_top = 0.0
	_control_center.anchor_bottom = 0.0
	_control_center.offset_left = -384.0
	_control_center.offset_right = -20.0
	_control_center.offset_top = 18.0
	_control_center.offset_bottom = 398.0

	var cc_st = StyleBoxFlat.new()
	cc_st.bg_color = Color(0.08, 0.095, 0.125, 0.92)
	cc_st.set_border_width_all(1)
	cc_st.border_color = Color(0.84, 0.88, 0.94, 0.24)
	cc_st.set_corner_radius_all(28)
	cc_st.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	cc_st.shadow_size = 24
	cc_st.shadow_offset = Vector2(0, 8)
	cc_st.set_content_margin_all(20)
	_control_center.add_theme_stylebox_override("panel", cc_st)
	parent_screen.add_child(_control_center)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_control_center.add_child(vbox)

	var hdr = HBoxContainer.new()
	vbox.add_child(hdr)
	var title = Label.new()
	title.text = "Centro de Control"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 0.98))
	if _font: title.add_theme_font_override("font", _font)
	hdr.add_child(title)

	var close_x = Button.new()
	close_x.text = "×"
	close_x.custom_minimum_size = Vector2(34, 34)
	close_x.add_theme_font_size_override("font_size", 20)
	close_x.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.9))
	var cx_st = StyleBoxFlat.new()
	cx_st.bg_color = Color(0.18, 0.20, 0.25, 0.85)
	cx_st.set_corner_radius_all(17)
	close_x.add_theme_stylebox_override("normal", cx_st)
	close_x.add_theme_stylebox_override("hover", cx_st)
	close_x.add_theme_stylebox_override("pressed", cx_st)
	close_x.pressed.connect(func(): _toggle_control_center(false))
	hdr.add_child(close_x)

	# Tarjeta de estado (Red y Batería)
	var status_row = PanelContainer.new()
	var sr_st = StyleBoxFlat.new()
	sr_st.bg_color = Color(0.12, 0.14, 0.18, 0.82)
	sr_st.set_corner_radius_all(18)
	sr_st.set_content_margin_all(14)
	status_row.add_theme_stylebox_override("panel", sr_st)
	vbox.add_child(status_row)

	var s_hbox = HBoxContainer.new()
	status_row.add_child(s_hbox)
	_cc_signal_label = Label.new()
	_cc_signal_label.text = "Red NT-" + signal_type
	_cc_signal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cc_signal_label.add_theme_font_size_override("font_size", 14)
	_cc_signal_label.add_theme_color_override("font_color", Color(0.90, 0.93, 0.97, 0.92))
	s_hbox.add_child(_cc_signal_label)
	_cc_battery_label = Label.new()
	_cc_battery_label.text = "Batería · %d%%" % int(battery_level)
	_cc_battery_label.add_theme_font_size_override("font_size", 14)
	_cc_battery_label.add_theme_color_override("font_color", C_GREEN)
	s_hbox.add_child(_cc_battery_label)

	# Control de brillo
	var b_lbl = Label.new()
	b_lbl.text = "Brillo de pantalla"
	b_lbl.add_theme_font_size_override("font_size", 13)
	b_lbl.add_theme_color_override("font_color", Color(0.70, 0.75, 0.82, 0.9))
	vbox.add_child(b_lbl)

	_cc_brightness_slider = HSlider.new()
	_cc_brightness_slider.min_value = 0.25
	_cc_brightness_slider.max_value = 1.0
	_cc_brightness_slider.step = 0.05
	_cc_brightness_slider.value = 1.0
	_cc_brightness_slider.value_changed.connect(func(v: float):
		if is_instance_valid(_brightness_dimmer):
			_brightness_dimmer.color = Color(0.0, 0.0, 0.0, clamp(1.0 - v, 0.0, 0.72))
	)
	vbox.add_child(_cc_brightness_slider)

	# Accesos rápidos 2x2
	var qgrid = GridContainer.new()
	qgrid.columns = 2
	qgrid.add_theme_constant_override("h_separation", 10)
	qgrid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(qgrid)

	var make_tile = func(txt: String, col: Color, cb: Callable) -> Button:
		var b = Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
		var bs = StyleBoxFlat.new()
		bs.bg_color = Color(col.r, col.g, col.b, 0.22)
		bs.set_border_width_all(1)
		bs.border_color = Color(col.r, col.g, col.b, 0.45)
		bs.set_corner_radius_all(16)
		var bh = bs.duplicate() as StyleBoxFlat
		bh.bg_color = Color(col.r, col.g, col.b, 0.36)
		b.add_theme_stylebox_override("normal", bs)
		b.add_theme_stylebox_override("hover", bh)
		b.add_theme_stylebox_override("pressed", bh)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(cb)
		return b

	_cc_mute_btn = make_tile.call("Sonido: ON", C_AMBER, func():
		_cc_muted = not _cc_muted
		AudioServer.set_bus_mute(0, _cc_muted)
		_cc_mute_btn.text = "Sonido: OFF" if _cc_muted else "Sonido: ON"
	)
	qgrid.add_child(_cc_mute_btn)
	qgrid.add_child(make_tile.call("Ir a Inicio", C_ACCENT, func():
		_toggle_control_center(false)
		_switch_app("home")
	))
	qgrid.add_child(make_tile.call("GPS Waze", C_GREEN, func():
		_toggle_control_center(false)
		_switch_app("waze")
	))
	qgrid.add_child(make_tile.call("Cerrar Tableta", C_RED, func():
		_toggle_control_center(false)
		close_phone()
	))

func _toggle_control_center(force_state = null) -> void:
	if not is_instance_valid(_control_center):
		return
	var next_state: bool = (not _cc_open) if force_state == null else bool(force_state)
	_cc_open = next_state
	_control_center.pivot_offset = Vector2(_control_center.size.x, 0.0)
	if next_state:
		_control_center.visible = true
		_control_center.scale = Vector2(0.88, 0.88)
		_control_center.modulate.a = 0.0
		var tw = create_tween().set_parallel(true)
		tw.tween_property(_control_center, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_control_center, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		var tw = create_tween().set_parallel(true)
		tw.tween_property(_control_center, "scale", Vector2(0.90, 0.90), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(_control_center, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func():
			if not _cc_open and is_instance_valid(_control_center):
				_control_center.visible = false
		)

func _show_gesture_hint(txt: String) -> void:
	if not is_instance_valid(_gesture_hint_label):
		return
	_gesture_hint_label.text = txt
	_gesture_hint_label.modulate.a = 1.0
	var tw = create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_gesture_hint_label, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# ═════════════════════════════════════════════════════════════════════════════
#  APP: GPS MAPAS  (Interfaz flotante estilo iPad Pro / Apple Maps Dark)
# ═════════════════════════════════════════════════════════════════════════════
func _setup_app_waze(_parent: Control) -> void:
	if not app_container_waze:
		return
	for child in app_container_waze.get_children():
		child.queue_free()

	minimap_viewport = null
	minimap_camera = null
	_red_vial_container = null
	_linea_gps_borde_2d = null
	linea_gps_2d = null
	dest_marker_2d = null
	player_dot_2d = null

	# 1. GPSManager2D conectado al TrafficNetworkManager3D del mapa actual
	var gps_mgr_script = load("res://sistema_trafico_gps/GPSManager2D.gd")
	var gps_view_script = load("res://sistema_trafico_gps/GPSMapView2D.gd")
	if gps_mgr_script:
		_waze_gps_manager = gps_mgr_script.new()
		_waze_gps_manager.name = "GPSManager2D"
		if player:
			_waze_gps_manager.set("tracked_target_3d", player)
		var tnm = get_tree().get_first_node_in_group("traffic_network_manager") if get_tree() else null
		if tnm:
			_waze_gps_manager.set("network_manager", tnm)
		app_container_waze.add_child(_waze_gps_manager)

	# 2. Mapa interactivo 2D a pantalla completa
	if gps_view_script:
		_waze_map_view = gps_view_script.new()
		_waze_map_view.name = "GPSMapView2D"
		_waze_map_view.set("modo_embebido", true)
		if is_instance_valid(_waze_gps_manager):
			_waze_map_view.set("gps_manager", _waze_gps_manager)
		_waze_map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		app_container_waze.add_child(_waze_map_view)
		if is_instance_valid(player) and _waze_map_view.has_method("configurar_objetivo"):
			_waze_map_view.call("configurar_objetivo", player)
		if _waze_map_view.has_signal("poi_selected"):
			_waze_map_view.connect("poi_selected", func(poi: Dictionary):
				var p_pos: Vector3 = poi.get("pos_3d", Vector3.ZERO)
				var p_lbl: String = str(poi.get("etiqueta", "Destino"))
				_fijar_destino_gps(p_lbl, p_pos)
			)

	# 3. Tarjeta lateral flotante de cristal (tamaño amplio y legible en celular)
	var sheet_panel = PanelContainer.new()
	sheet_panel.name = "MapsFloatingSheet"
	sheet_panel.anchor_left = 0.0; sheet_panel.anchor_right = 0.0
	sheet_panel.anchor_top = 0.0; sheet_panel.anchor_bottom = 1.0
	sheet_panel.offset_left = 22; sheet_panel.offset_right = 560
	sheet_panel.offset_top = 22; sheet_panel.offset_bottom = -96
	sheet_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sh_st = StyleBoxFlat.new()
	sh_st.bg_color = Color(0.065, 0.078, 0.102, 0.92)
	sh_st.set_border_width_all(1)
	sh_st.border_color = Color(0.84, 0.88, 0.94, 0.22)
	sh_st.set_corner_radius_all(28)
	sh_st.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	sh_st.shadow_size = 24
	sh_st.shadow_offset = Vector2(0, 8)
	sh_st.set_content_margin_all(24)
	sheet_panel.add_theme_stylebox_override("panel", sh_st)
	app_container_waze.add_child(sheet_panel)

	var sheet_vbox = VBoxContainer.new()
	sheet_vbox.add_theme_constant_override("separation", 16)
	sheet_panel.add_child(sheet_vbox)

	# Cabecera limpia con icono SVG de Mapas + Mapa activo
	var hdr_hbox = HBoxContainer.new()
	hdr_hbox.add_theme_constant_override("separation", 16)
	sheet_vbox.add_child(hdr_hbox)

	var map_ico = TextureRect.new()
	map_ico.texture = load("res://recursos/iconos app/app_mapa.svg") as Texture2D
	map_ico.custom_minimum_size = Vector2(64, 64)
	map_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr_hbox.add_child(map_ico)

	var hdr_titles = VBoxContainer.new()
	hdr_titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_titles.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_titles.add_theme_constant_override("separation", 4)
	hdr_hbox.add_child(hdr_titles)

	var title_lbl = Label.new()
	title_lbl.text = "Mapas"
	title_lbl.add_theme_font_size_override("font_size", 38)
	title_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 0.98))
	if _font: title_lbl.add_theme_font_override("font", _font)
	hdr_titles.add_child(title_lbl)

	_waze_map_name_label = Label.new()
	_waze_map_name_label.text = _obtener_nombre_mapa_actual()
	_waze_map_name_label.add_theme_font_size_override("font_size", 20)
	_waze_map_name_label.add_theme_color_override("font_color", C_AMBER)
	hdr_titles.add_child(_waze_map_name_label)

	# Buscador redondeado amplio para toque cómodo en celular
	search_line_edit = LineEdit.new()
	search_line_edit.name = "SearchLineEdit"
	search_line_edit.custom_minimum_size = Vector2(0, 68)
	search_line_edit.placeholder_text = "Buscar lugar o ruta..."
	if _font: search_line_edit.add_theme_font_override("font", _font)
	search_line_edit.add_theme_font_size_override("font_size", 24)
	search_line_edit.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99))
	search_line_edit.add_theme_color_override("placeholder_color", Color(0.62, 0.68, 0.76, 0.88))
	var sl_style = StyleBoxFlat.new()
	sl_style.bg_color = Color(0.11, 0.13, 0.17, 0.94)
	sl_style.set_border_width_all(1)
	sl_style.border_color = Color(0.84, 0.88, 0.94, 0.20)
	sl_style.set_corner_radius_all(18)
	sl_style.content_margin_left = 20; sl_style.content_margin_right = 16
	sl_style.content_margin_top = 10; sl_style.content_margin_bottom = 10
	var sl_focus = sl_style.duplicate() as StyleBoxFlat
	sl_focus.border_color = C_AMBER
	search_line_edit.add_theme_stylebox_override("normal", sl_style)
	search_line_edit.add_theme_stylebox_override("focus", sl_focus)
	sheet_vbox.add_child(search_line_edit)
	search_line_edit.text_changed.connect(_on_search_text_changed)
	search_line_edit.focus_entered.connect(_show_search_dropdown)

	# Filtros táctiles grandes tipo chip
	var filter_flow = HFlowContainer.new()
	filter_flow.add_theme_constant_override("h_separation", 10)
	filter_flow.add_theme_constant_override("v_separation", 10)
	sheet_vbox.add_child(filter_flow)

	var categories = [
		["Todos", "TODOS"],
		["Gasolineras", "GASOLINERA"],
		["Talleres", "TALLER"],
		["Logistica", "SERVICIOS"],
		["Parqueos", "PROPIEDADES"]
	]
	for cat_info in categories:
		var pill_btn = Button.new()
		pill_btn.text = cat_info[0]
		pill_btn.custom_minimum_size = Vector2(0, 50)
		pill_btn.add_theme_font_size_override("font_size", 20)
		var cat_key: String = cat_info[1]
		_aplicar_estilo_pill_filtro(pill_btn, active_waze_category == cat_key)
		pill_btn.set_meta("cat_key", cat_key)
		pill_btn.pressed.connect(func():
			active_waze_category = cat_key
			search_dropdown_container.visible = true
			_populate_dropdown(search_line_edit.text)
			for child in filter_flow.get_children():
				if child is Button:
					var child_cat = child.get_meta("cat_key") if child.has_meta("cat_key") else ""
					_aplicar_estilo_pill_filtro(child, child_cat == active_waze_category)
		)
		filter_flow.add_child(pill_btn)

	# Tarjeta de ruta activa (dentro del panel lateral)
	var route_card = PanelContainer.new()
	var rc_bg = StyleBoxFlat.new()
	rc_bg.bg_color = Color(0.11, 0.13, 0.17, 0.84)
	rc_bg.set_border_width_all(1)
	rc_bg.border_color = Color(0.88, 0.68, 0.28, 0.35)
	rc_bg.set_corner_radius_all(18)
	rc_bg.set_content_margin_all(16)
	route_card.add_theme_stylebox_override("panel", rc_bg)
	sheet_vbox.add_child(route_card)

	var route_hbox = HBoxContainer.new()
	route_hbox.add_theme_constant_override("separation", 12)
	route_card.add_child(route_hbox)

	_waze_route_label = Label.new()
	_waze_route_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_waze_route_label.text = "Toca un icono o busca un destino"
	_waze_route_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_waze_route_label.add_theme_font_size_override("font_size", 22)
	_waze_route_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.95))
	route_hbox.add_child(_waze_route_label)

	_waze_cancel_btn = Button.new()
	_waze_cancel_btn.text = "×"
	_waze_cancel_btn.tooltip_text = "Cancelar ruta"
	_waze_cancel_btn.custom_minimum_size = Vector2(50, 50)
	_waze_cancel_btn.visible = not ruta_activa_3d.is_empty()
	_waze_cancel_btn.add_theme_font_size_override("font_size", 28)
	_waze_cancel_btn.add_theme_color_override("font_color", Color.WHITE)
	var cl_style = StyleBoxFlat.new()
	cl_style.bg_color = Color(0.68, 0.22, 0.22, 0.92)
	cl_style.set_corner_radius_all(25)
	_waze_cancel_btn.add_theme_stylebox_override("normal", cl_style)
	_waze_cancel_btn.add_theme_stylebox_override("hover", cl_style)
	_waze_cancel_btn.add_theme_stylebox_override("pressed", cl_style)
	_waze_cancel_btn.pressed.connect(func():
		if gps_line:
			gps_line.clear_route()
		if is_instance_valid(search_line_edit):
			search_line_edit.text = ""
		limpiar_ruta_mapa()
	)
	route_hbox.add_child(_waze_cancel_btn)

	# Lista desplegable de lugares reales del mapa dentro de la tarjeta
	search_dropdown_container = ScrollContainer.new()
	search_dropdown_container.visible = true
	search_dropdown_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	search_dropdown_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet_vbox.add_child(search_dropdown_container)

	search_dropdown_list = VBoxContainer.new()
	search_dropdown_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_dropdown_list.add_theme_constant_override("separation", 10)
	search_dropdown_container.add_child(search_dropdown_list)

	# 4. Controles de zoom grandes en cápsula vertical (abajo derecha)
	var zoom_card = PanelContainer.new()
	zoom_card.anchor_left = 1.0; zoom_card.anchor_right = 1.0
	zoom_card.anchor_top = 1.0; zoom_card.anchor_bottom = 1.0
	zoom_card.offset_left = -106; zoom_card.offset_right = -22
	zoom_card.offset_top = -296; zoom_card.offset_bottom = -126
	var zc_st = StyleBoxFlat.new()
	zc_st.bg_color = Color(0.065, 0.078, 0.102, 0.90)
	zc_st.set_border_width_all(1)
	zc_st.border_color = Color(0.84, 0.88, 0.94, 0.25)
	zc_st.set_corner_radius_all(30)
	zc_st.shadow_color = Color(0, 0, 0, 0.48)
	zc_st.shadow_size = 16
	zc_st.set_content_margin_all(6)
	zoom_card.add_theme_stylebox_override("panel", zc_st)
	app_container_waze.add_child(zoom_card)

	var zoom_vbox = VBoxContainer.new()
	zoom_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	zoom_vbox.add_theme_constant_override("separation", 4)
	zoom_card.add_child(zoom_vbox)

	var mk_flat_map_btn = func(txt: String, cb: Callable) -> Button:
		var b = Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(70, 70)
		b.flat = true
		b.add_theme_font_size_override("font_size", 40)
		b.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99))
		b.add_theme_color_override("font_hover_color", C_AMBER)
		b.pressed.connect(cb)
		return b

	zoom_vbox.add_child(mk_flat_map_btn.call("+", func():
		if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("zoom_in"):
			_waze_map_view.call("zoom_in")
	))
	var z_div = ColorRect.new()
	z_div.color = Color(0.84, 0.88, 0.94, 0.20)
	z_div.custom_minimum_size = Vector2(46, 1)
	z_div.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	zoom_vbox.add_child(z_div)
	zoom_vbox.add_child(mk_flat_map_btn.call("−", func():
		if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("zoom_out"):
			_waze_map_view.call("zoom_out")
	))

	# Botón circular grande de centrar justo debajo de la cápsula de zoom
	recenter_button = Button.new()
	recenter_button.text = "◎"
	recenter_button.tooltip_text = "Centrar en mi ubicacion"
	recenter_button.visible = true
	recenter_button.anchor_left = 1.0; recenter_button.anchor_right = 1.0
	recenter_button.anchor_top = 1.0; recenter_button.anchor_bottom = 1.0
	recenter_button.offset_left = -106; recenter_button.offset_right = -22
	recenter_button.offset_top = -106; recenter_button.offset_bottom = -22
	recenter_button.add_theme_font_size_override("font_size", 38)
	recenter_button.add_theme_color_override("font_color", C_AMBER)
	var rc_st = StyleBoxFlat.new()
	rc_st.bg_color = Color(0.065, 0.078, 0.102, 0.90)
	rc_st.set_border_width_all(1)
	rc_st.border_color = Color(0.84, 0.88, 0.94, 0.25)
	rc_st.set_corner_radius_all(42)
	rc_st.shadow_color = Color(0, 0, 0, 0.48)
	rc_st.shadow_size = 16
	var rc_hover = rc_st.duplicate() as StyleBoxFlat
	rc_hover.border_color = C_AMBER
	recenter_button.add_theme_stylebox_override("normal", rc_st)
	recenter_button.add_theme_stylebox_override("hover", rc_hover)
	recenter_button.add_theme_stylebox_override("pressed", rc_hover)
	recenter_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	recenter_button.pressed.connect(func():
		if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("centrar_en_jugador"):
			_waze_map_view.call("centrar_en_jugador")
	)
	app_container_waze.add_child(recenter_button)

	# 5. Cápsula legible de coordenadas abajo a la izquierda (al lado de Atras)
	var coords_card = PanelContainer.new()
	coords_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coords_card.anchor_left = 0.0; coords_card.anchor_right = 0.0
	coords_card.anchor_top = 1.0; coords_card.anchor_bottom = 1.0
	coords_card.offset_left = 216; coords_card.offset_right = 560
	coords_card.offset_top = -74; coords_card.offset_bottom = -18
	var cc_st = StyleBoxFlat.new()
	cc_st.bg_color = Color(0.065, 0.078, 0.102, 0.88)
	cc_st.set_border_width_all(1)
	cc_st.border_color = Color(0.84, 0.88, 0.94, 0.22)
	cc_st.set_corner_radius_all(28)
	cc_st.content_margin_left = 20; cc_st.content_margin_right = 20
	cc_st.content_margin_top = 8; cc_st.content_margin_bottom = 8
	coords_card.add_theme_stylebox_override("panel", cc_st)
	app_container_waze.add_child(coords_card)

	_waze_coords_label = Label.new()
	_waze_coords_label.name = "CoordsLabel"
	_waze_coords_label.text = "X 0 m · Z 0 m"
	_waze_coords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waze_coords_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_waze_coords_label.add_theme_font_size_override("font_size", 22)
	_waze_coords_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96, 0.94))
	coords_card.add_child(_waze_coords_label)

	# Poblar lugares reales al abrir la app
	call_deferred("_populate_dropdown", "")

func _obtener_nombre_mapa_actual() -> String:
	var tree := get_tree()
	if tree and tree.current_scene:
		if tree.current_scene == self:
			return "Vista previa (sin mapa)"
		var nom := str(tree.current_scene.name).strip_edges()
		if not nom.is_empty():
			return "Mapa: " + nom
	return "Mapa activo"

func _fijar_destino_gps(dest_name: String, coords: Vector3) -> void:
	var start_pos := player.global_position if is_instance_valid(player) else Vector3.ZERO
	if is_instance_valid(player) and player.get("_conduciendo") == true and is_instance_valid(player.get("_vehiculo_actual")):
		var veh = player.get("_vehiculo_actual")
		if veh is Node3D:
			start_pos = (veh as Node3D).global_position

	# 1. Intentar ruta real por TrafficNetworkManager3D / GPSManager2D
	var ruta := PackedVector3Array()
	var tnm = get_tree().get_first_node_in_group("traffic_network_manager") if get_tree() else null
	if tnm and tnm.has_method("find_route_points"):
		ruta = tnm.call("find_route_points", start_pos, coords)
	# 2. Fallback a GPSRutaLinea (NavigationServer3D / RoadPoints)
	if ruta.size() < 2 and gps_line and gps_line.has_method("calcular_ruta_inmediata"):
		ruta = gps_line.call("calcular_ruta_inmediata", start_pos, coords)
	if ruta.size() < 2:
		ruta = PackedVector3Array([start_pos, coords])

	if gps_line:
		gps_line.set_destination(coords)
	trazar_ruta_mapa(ruta)

	if get_tree() and get_tree().root:
		get_tree().root.set_meta("destino_gps_mapa", {"nombre": dest_name, "pos": coords})

	if is_instance_valid(search_line_edit):
		search_line_edit.text = dest_name
		search_line_edit.release_focus()
	if is_instance_valid(search_dropdown_container):
		search_dropdown_container.visible = false

	var dist_m := start_pos.distance_to(coords)
	var dist_text := ("%.1f km" % (dist_m / 1000.0)) if dist_m >= 1000.0 else ("%d m" % int(dist_m))
	if is_instance_valid(_waze_route_label):
		_waze_route_label.text = "%s · %s" % [dest_name, dist_text]
	if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("enfocar_posicion_3d"):
		_waze_map_view.call("enfocar_posicion_3d", coords)
	notificar("Ruta trazada a %s (%s)" % [dest_name, dist_text], "exito")

# ─── API PARA ACTUALIZAR GPS DESDE MENSAJERO.GD ──────────────────────────

func trazar_ruta_mapa(ruta_3d: PackedVector3Array) -> void:
	ruta_activa_3d = ruta_3d
	if _linea_gps_borde_2d:
		_linea_gps_borde_2d.visible = true
	if linea_gps_2d:
		linea_gps_2d.visible = true
	if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("establecer_ruta_3d"):
		_waze_map_view.call("establecer_ruta_3d", ruta_3d)
	if is_instance_valid(_waze_cancel_btn):
		_waze_cancel_btn.visible = not ruta_3d.is_empty()

func limpiar_ruta_mapa() -> void:
	ruta_activa_3d.clear()
	if _linea_gps_borde_2d:
		_linea_gps_borde_2d.clear_points()
		_linea_gps_borde_2d.visible = false
	if linea_gps_2d:
		linea_gps_2d.clear_points()
		linea_gps_2d.visible = false
	if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("limpiar_ruta"):
		_waze_map_view.call("limpiar_ruta")
	if is_instance_valid(_waze_cancel_btn):
		_waze_cancel_btn.visible = false
	if is_instance_valid(_waze_route_label):
		_waze_route_label.text = "Toca un icono o busca un destino"
	if get_tree() and get_tree().root and get_tree().root.has_meta("destino_gps_mapa"):
		get_tree().root.remove_meta("destino_gps_mapa")

func _actualizar_red_vial_waze_2d() -> void:
	if not is_open or current_app != "waze" or not is_instance_valid(minimap_camera) or not is_instance_valid(_red_vial_container):
		return
		
	# Escanear nodos de carriles cada 3 segundos en lugar de cada tick
	_waze_lane_scan_timer += GPS_UPDATE_INTERVAL
	if _cached_waze_lanes.is_empty() or _waze_lane_scan_timer >= 3.0:
		_waze_lane_scan_timer = 0.0
		_cached_waze_lanes.clear()
		var vistos_l: Dictionary = {}
		var group_lanes = get_tree().get_nodes_in_group("traffic_lanes")
		for gl in group_lanes:
			if is_instance_valid(gl) and not vistos_l.has(gl.get_instance_id()):
				vistos_l[gl.get_instance_id()] = true
				_cached_waze_lanes.append(gl)
		for node in get_tree().get_nodes_in_group("traffic_network_manager"):
			if node and "lanes" in node and node.lanes is Array:
				for ln in node.lanes:
					if is_instance_valid(ln) and not vistos_l.has(ln.get_instance_id()):
						vistos_l[ln.get_instance_id()] = true
						_cached_waze_lanes.append(ln)
			if node and "all_paths" in node and node.all_paths is Array:
				for ap in node.all_paths:
					if is_instance_valid(ap) and not vistos_l.has(ap.get_instance_id()):
						vistos_l[ap.get_instance_id()] = true
						_cached_waze_lanes.append(ap)

	var cam_pos = minimap_camera.global_position

	for lane in _cached_waze_lanes:
		if not is_instance_valid(lane) or not "curve" in lane or not lane.curve:
			continue
			
		var line_2d: Line2D = _red_vial_lines.get(lane, null)
		if not is_instance_valid(line_2d):
			line_2d = Line2D.new()
			line_2d.width = 4.0
			line_2d.default_color = Color(0.18, 0.48, 0.82, 0.45) # Azul Waze suave para carril
			line_2d.joint_mode = Line2D.LINE_JOINT_ROUND
			line_2d.begin_cap_mode = Line2D.LINE_CAP_ROUND
			line_2d.end_cap_mode = Line2D.LINE_CAP_ROUND
			line_2d.antialiased = true
			_red_vial_container.add_child(line_2d)
			_red_vial_lines[lane] = line_2d
			
		# Culling por distancia a la cámara del minimapa (> 160m)
		if lane.global_position.distance_to(cam_pos) > 160.0:
			line_2d.visible = false
			continue
			
		line_2d.visible = true
		line_2d.clear_points()
		
		# Obtener puntos muestreados con paso amplio (8m)
		var sampled_pts: PackedVector3Array
		if lane.has_method("get_sampled_points"):
			sampled_pts = lane.get_sampled_points(8.0)
		else:
			var curve: Curve3D = lane.curve
			sampled_pts = curve.get_baked_points()
		
		var step_stride = 1
		if sampled_pts.size() > 16:
			step_stride = 2
			
		for i in range(0, sampled_pts.size(), step_stride):
			var world_pt = lane.to_global(sampled_pts[i])
			if not minimap_camera.is_position_behind(world_pt):
				var p2d = minimap_camera.unproject_position(world_pt)
				line_2d.add_point(p2d)

# ─── Arrastre de camara GPS ──────────────────────────────────────────────────
func _on_minimap_gui_input(event: InputEvent) -> void:
	var is_drag = (event is InputEventScreenDrag) or \
		(event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if is_drag:
		follow_player_camera = false
		recenter_button.visible = true
		var factor = minimap_camera.size / minimap_viewport.size.x
		minimap_camera.global_position.x -= event.relative.x * factor
		minimap_camera.global_position.z -= event.relative.y * factor
		if is_instance_valid(minimap_viewport):
			minimap_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func _show_search_dropdown() -> void:
	search_dropdown_container.visible = true
	_populate_dropdown("")

func _on_search_text_changed(t: String) -> void:
	_populate_dropdown(t)

func _aplicar_estilo_pill_filtro(btn: Button, activo: bool) -> void:
	if not is_instance_valid(btn):
		return
	var bg_col = Color(0.88, 0.68, 0.28, 0.26) if activo else Color(0.11, 0.13, 0.17, 0.86)
	var text_col = Color(1.0, 0.92, 0.72) if activo else Color(0.76, 0.80, 0.88)
	var border_col = Color(0.88, 0.68, 0.28, 0.82) if activo else Color(0.84, 0.88, 0.94, 0.14)

	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)

	var st = StyleBoxFlat.new()
	st.bg_color = bg_col
	st.set_border_width_all(1)
	st.border_color = border_col
	st.set_corner_radius_all(16)
	st.content_margin_left = 12; st.content_margin_right = 12
	st.content_margin_top = 4; st.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", st)

	var h_st = st.duplicate() as StyleBoxFlat
	h_st.bg_color = Color(0.88, 0.68, 0.28, 0.36) if activo else Color(0.16, 0.19, 0.25, 0.92)
	btn.add_theme_stylebox_override("hover", h_st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _populate_dropdown(filter: String) -> void:
	for c in search_dropdown_list.get_children():
		c.queue_free()

	# Recolectar los POIs REALES del mapa actual desde GPSMapView2D
	var items: Array[Dictionary] = []
	if is_instance_valid(_waze_map_view) and _waze_map_view.has_method("obtener_pois"):
		for poi in _waze_map_view.call("obtener_pois"):
			if poi is Dictionary and poi.has("pos_3d"):
				items.append(poi)

	# Si no hay POIs escaneados aún, forzar reescaneo inmediato
	if items.is_empty() and is_instance_valid(_waze_map_view) and _waze_map_view.has_method("forzar_reescaneo"):
		_waze_map_view.call("forzar_reescaneo")
		for poi in _waze_map_view.call("obtener_pois"):
			if poi is Dictionary and poi.has("pos_3d"):
				items.append(poi)

	var ref_pos := player.global_position if is_instance_valid(player) else Vector3.ZERO
	var q := filter.to_lower().strip_edges()

	# Ordenar por cercanía al jugador
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return ref_pos.distance_squared_to(a["pos_3d"] as Vector3) < ref_pos.distance_squared_to(b["pos_3d"] as Vector3)
	)

	var agregados := 0
	for poi in items:
		var tipo: String = str(poi.get("tipo", "")).to_lower()
		var etiqueta: String = str(poi.get("etiqueta", "Destino"))
		var coords: Vector3 = poi["pos_3d"] as Vector3

		if active_waze_category != "TODOS":
			var matches_cat := false
			if active_waze_category == "GASOLINERA" and tipo == "gasolinera":
				matches_cat = true
			elif active_waze_category == "TALLER" and tipo == "mecanico":
				matches_cat = true
			elif active_waze_category == "SERVICIOS" and tipo in ["mensajeria", "carga", "descarga", "alquiler_trailer"]:
				matches_cat = true
			elif active_waze_category == "PROPIEDADES" and tipo == "estacionamiento":
				matches_cat = true
			if not matches_cat:
				continue

		if q != "" and not etiqueta.to_lower().contains(q) and not tipo.contains(q):
			continue

		var dist_m := ref_pos.distance_to(coords)
		var dist_str := ("%.1f km" % (dist_m / 1000.0)) if dist_m >= 1000.0 else ("%d m" % int(dist_m))

		var btn = Button.new()
		btn.text = "%s   ·   %s" % [etiqueta, dist_str]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 68)
		btn.add_theme_font_size_override("font_size", 22)
		btn.add_theme_color_override("font_color", Color(0.95, 0.96, 0.99))
		if _font: btn.add_theme_font_override("font", _font)

		var s = StyleBoxFlat.new()
		s.bg_color = Color(0.10, 0.12, 0.17, 0.94)
		s.set_border_width_all(1)
		s.border_color = Color(0.84, 0.88, 0.94, 0.18)
		s.content_margin_left = 20; s.content_margin_top = 12; s.content_margin_bottom = 12
		s.set_corner_radius_all(14)
		btn.add_theme_stylebox_override("normal", s)

		var sh = s.duplicate() as StyleBoxFlat
		sh.bg_color = Color(0.16, 0.20, 0.28, 0.98)
		sh.border_color = C_AMBER
		btn.add_theme_stylebox_override("hover", sh)
		btn.pressed.connect(func(): _fijar_destino_gps(etiqueta, coords))
		search_dropdown_list.add_child(btn)
		agregados += 1

	if agregados == 0:
		var empty_lbl = Label.new()
		empty_lbl.text = "No se encontraron lugares en este mapa."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 20)
		empty_lbl.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84, 0.90))
		search_dropdown_list.add_child(empty_lbl)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or (event.keycode == KEY_TAB and current_app != "videos"))):
		if not is_open and Time.get_ticks_msec() - _ready_msec < 500:
			return
		toggle_phone()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey and (event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE):
		# Jamás procesar la barra espaciadora en el Celular/Tableta (reservada para el salto del jugador)
		if is_instance_valid(open_button) and open_button.has_focus():
			open_button.release_focus()
		return

	if event is InputEventScreenTouch and event.pressed:
		if search_dropdown_container and search_dropdown_container.visible:
			if not search_dropdown_container.get_global_rect().has_point(event.position) and \
			   not search_line_edit.get_global_rect().has_point(event.position):
				search_dropdown_container.visible = false

	# ─── Gestos táctiles y de mouse estilo iPad Pro ───────────────────────────
	if not is_open or Engine.is_editor_hint() or not is_instance_valid(phone_frame):
		return

	var is_press := false
	var is_release := false
	var is_drag := false
	var ev_pos := Vector2.ZERO
	if event is InputEventScreenTouch:
		is_press = event.pressed
		is_release = not event.pressed
		ev_pos = event.position
	elif event is InputEventScreenDrag:
		is_drag = true
		ev_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		is_press = event.pressed
		is_release = not event.pressed
		ev_pos = event.position
	elif event is InputEventMouseMotion and _gesture_active:
		is_drag = true
		ev_pos = event.position

	if is_press:
		# Si se tocó directamente el botón HUD de abrir/cerrar, dejar que el botón maneje su propio toggle
		if is_instance_valid(open_button) and open_button.visible and open_button.get_global_rect().has_point(ev_pos):
			return

		var frame_rect: Rect2 = phone_frame.get_global_rect()
		# 1. Tocar fuera de la tableta → cerrar (salvo misiones en pantalla completa o Play NT/WebView)
		if current_app != "missions" and current_app != "videos" and not frame_rect.has_point(ev_pos):
			if _cc_open:
				_toggle_control_center(false)
			else:
				close_phone()
			get_viewport().set_input_as_handled()
			return

		# 2. Cerrar Centro de Control al tocar fuera de él
		if _cc_open and is_instance_valid(_control_center) and not _control_center.get_global_rect().has_point(ev_pos):
			_toggle_control_center(false)

		# 3. Detectar inicio de gesto en bordes de la pantalla
		var scr_rect: Rect2 = screen_panel.get_global_rect() if is_instance_valid(screen_panel) else frame_rect
		_gesture_active = false
		_gesture_type = ""
		_gesture_triggered = false
		_gesture_start_pos = ev_pos
		_gesture_last_pos = ev_pos
		_gesture_start_msec = Time.get_ticks_msec()
		_gesture_base_frame_pos = phone_frame.position

		if ev_pos.y >= frame_rect.end.y - 54.0 and ev_pos.x >= scr_rect.position.x + scr_rect.size.x * 0.22 and ev_pos.x <= scr_rect.end.x - scr_rect.size.x * 0.22:
			_gesture_active = true
			_gesture_type = "home_up"
		elif current_app != "home" and current_app != "missions" and ev_pos.x <= scr_rect.position.x + 48.0 and ev_pos.y >= scr_rect.position.y + 60.0 and ev_pos.y <= scr_rect.end.y - 60.0:
			_gesture_active = true
			_gesture_type = "back_right"
		elif ev_pos.y <= scr_rect.position.y + 52.0 and ev_pos.x >= scr_rect.end.x - scr_rect.size.x * 0.36:
			_gesture_active = true
			_gesture_type = "cc_down"

	elif is_drag and _gesture_active:
		_gesture_last_pos = ev_pos
		var delta_vec: Vector2 = ev_pos - _gesture_start_pos
		if _gesture_type == "home_up":
			# Feedback físico tipo iPadOS al arrastrar el indicador inferior hacia arriba
			var pull_up: float = clamp(-delta_vec.y, 0.0, 140.0)
			var ratio: float = pull_up / 140.0
			phone_frame.position.y = _gesture_base_frame_pos.y - pull_up * 0.28
			phone_frame.scale = Vector2.ONE * lerp(1.0, 0.94, ratio)
			if is_instance_valid(_swipe_bar_node):
				_swipe_bar_node.modulate = Color(1.0, 0.90, 0.65, 0.95) if pull_up > 56.0 else Color.WHITE
			if pull_up > 68.0 and not _gesture_triggered:
				_gesture_triggered = true
				_show_gesture_hint("Inicio" if current_app != "home" else "Cerrar tableta")
		elif _gesture_type == "cc_down" and delta_vec.y > 46.0 and not _gesture_triggered:
			_gesture_triggered = true
			_toggle_control_center(true)
			_show_gesture_hint("Centro de Control")
			_gesture_active = false
		elif _gesture_type == "back_right" and delta_vec.x > 68.0 and not _gesture_triggered:
			_gesture_triggered = true
			_show_gesture_hint("‹ Atrás")
			_on_tablet_back_pressed()
			_gesture_active = false

	elif is_release and _gesture_active:
		var delta_vec: Vector2 = _gesture_last_pos - _gesture_start_pos
		var elapsed_ms: int = Time.get_ticks_msec() - _gesture_start_msec
		var gtype: String = _gesture_type
		_gesture_active = false
		_gesture_type = ""
		if is_instance_valid(_swipe_bar_node):
			_swipe_bar_node.modulate = Color.WHITE

		if gtype == "home_up":
			# Restaurar posición y escala con rebote suave
			var tw_reset = create_tween().set_parallel(true)
			tw_reset.tween_property(phone_frame, "position:y", _gesture_base_frame_pos.y, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw_reset.tween_property(phone_frame, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

			var es_swipe_arriba: bool = (-delta_vec.y >= 56.0)
			var es_tap_barra: bool = (abs(delta_vec.y) < 18.0 and abs(delta_vec.x) < 36.0 and elapsed_ms < 280)
			if es_swipe_arriba:
				if current_app != "home":
					_switch_app("home")
				else:
					close_phone()
			elif es_tap_barra and current_app != "home":
				_switch_app("home")

var bank_transactions: Array = [
	{"type": "in", "desc": "Bono de Bienvenida Banco", "amount": 150000, "date": "Hoy"},
]
var bank_investment_balance: float = 0.0
var bank_loan_balance: float = 0.0
var bank_interactive_container: MarginContainer = null

# ── Variables de Préstamo de Libre Inversión por Días Reales y Score Financiero ──
var nequi_loan_state: Dictionary = {
	"activo": false,
	"monto_original": 0.0,
	"saldo_pendiente": 0.0,
	"plazo_dias": 10,
	"cuota_diaria": 0.0,
	"cuotas_pagadas": 0,
	"dia_real_inicio": 0,
	"ultimo_dia_pago": -1,
	"ultimo_dia_evaluado": 0,
	"dias_mora_actuales": 0,
	"dias_mora_historicos": 0,
	"score_financiero": 550
}
var _plazo_seleccionado_dias: int = 10
var _recordatorio_nequi_timer: float = 0.0
var _bank_score_label: Label = null
var _bank_cupo_label: Label = null
var _bank_mora_label: Label = null

# Paleta Nequi Azul y Blanco
const NEQUI_BG_LIGHT     := Color(0.06, 0.07, 0.09, 0.96) # Dark glass base de UIVehiculo
const NEQUI_CARD_WHITE   := Color(0.08, 0.09, 0.12, 0.85) # Tarjeta vidrio oscuro
const NEQUI_BLUE_PRIMARY := Color(0.20, 0.60, 1.00, 1.00) # Azul neon acento
const NEQUI_BLUE_DEEP    := Color(0.95, 0.96, 0.98, 1.00) # Titulo claro de alto contraste
const NEQUI_BLUE_ACCENT  := Color(0.30, 0.70, 1.00, 1.00) # Azul brillante
const NEQUI_BORDER_SOFT  := Color(0.78, 0.81, 0.85, 0.20) # Borde metalico translucido (1px)
const NEQUI_TEXT_DARK    := Color(0.95, 0.96, 0.98, 1.00) # Texto claro legible
const NEQUI_TEXT_MUTED   := Color(0.68, 0.72, 0.76, 0.90) # Texto secundario claro

func _obtener_dia_real_actual() -> int:
	var unix_col: int = int(Time.get_unix_time_from_system()) - (5 * 3600)
	return int(floor(float(unix_col) / 86400.0))

func _obtener_fecha_hora_texto() -> String:
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	return "%02d/%02d %02d:%02d" % [
		int(dt.get("day", 1)),
		int(dt.get("month", 1)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0))
	]

func _calcular_cupo_maximo_nequi() -> float:
	var score: int = int(nequi_loan_state.get("score_financiero", 550))
	var mora_hist: int = int(nequi_loan_state.get("dias_mora_historicos", 0))
	var cupo_base: float = 100000.0
	if score >= 800:
		cupo_base = 3500000.0
	elif score >= 700:
		cupo_base = 1500000.0
	elif score >= 600:
		cupo_base = 600000.0
	elif score >= 500:
		cupo_base = 250000.0
	elif score >= 400:
		cupo_base = 100000.0
	else:
		cupo_base = 50000.0

	var factor_mora: float = clampf(1.0 - (float(mora_hist) * 0.12), 0.20, 1.0)
	var cupo_final: float = round(cupo_base * factor_mora / 10000.0) * 10000.0
	return maxf(cupo_final, 20000.0)

func registrar_movimiento_nequi(tipo: String, descripcion: String, monto: float) -> void:
	_load_bank_config()
	bank_transactions.push_front({
		"type": tipo,
		"desc": descripcion,
		"amount": round(absf(monto)),
		"date": _obtener_fecha_hora_texto()
	})
	if bank_transactions.size() > 60:
		bank_transactions.resize(60)
	_save_bank_config()
	_update_bank_display()

func _verificar_mora_y_recordatorio_nequi(mostrar_notificacion_inicio: bool = false) -> void:
	if not nequi_loan_state.get("activo", false):
		return

	var dia_actual: int = _obtener_dia_real_actual()
	var dia_inicio: int = int(nequi_loan_state.get("dia_real_inicio", dia_actual))
	var ultimo_eval: int = int(nequi_loan_state.get("ultimo_dia_evaluado", dia_inicio))
	var cuotas_pagadas: int = int(nequi_loan_state.get("cuotas_pagadas", 0))
	var plazo: int = max(int(nequi_loan_state.get("plazo_dias", 10)), 1)

	var dias_transcurridos: int = max(0, dia_actual - dia_inicio)
	var cuotas_exigibles: int = clampi(dias_transcurridos, 0, plazo)

	if dia_actual > ultimo_eval:
		var deficit: int = max(0, cuotas_exigibles - cuotas_pagadas)
		if deficit > 0:
			var nuevos_mora: int = mini(deficit, dia_actual - ultimo_eval)
			nequi_loan_state["dias_mora_actuales"] = int(nequi_loan_state.get("dias_mora_actuales", 0)) + nuevos_mora
			nequi_loan_state["dias_mora_historicos"] = int(nequi_loan_state.get("dias_mora_historicos", 0)) + nuevos_mora
			nequi_loan_state["score_financiero"] = clampi(int(nequi_loan_state.get("score_financiero", 550)) - (nuevos_mora * 25), 300, 850)
		nequi_loan_state["ultimo_dia_evaluado"] = dia_actual
		_save_bank_config()

	var ultimo_pago: int = int(nequi_loan_state.get("ultimo_dia_pago", -1))
	var cuota_hoy_pendiente: bool = (ultimo_pago < dia_actual) and (cuotas_pagadas < plazo)
	var mora_actual: int = int(nequi_loan_state.get("dias_mora_actuales", 0))
	var valor_cuota: float = float(nequi_loan_state.get("cuota_diaria", 10000.0))

	if mostrar_notificacion_inicio and (cuota_hoy_pendiente or mora_actual > 0):
		var tree = get_tree()
		if tree:
			tree.create_timer(3.5, true).timeout.connect(func():
				if mora_actual > 0:
					notificar("🔔 Banco: Tienes %d día(s) de mora. Paga tu cuota de %s para no afectar tu cupo." % [mora_actual, _formatear_pesos_colombianos(valor_cuota)], "alerta")
				else:
					notificar("🔔 Recordatorio Banco: Recuerda pagar hoy tu cuota diaria de %s." % _formatear_pesos_colombianos(valor_cuota), "info")
			, CONNECT_ONE_SHOT)

func _procesar_recordatorios_nequi(delta: float) -> void:
	if not nequi_loan_state.get("activo", false):
		return
	_recordatorio_nequi_timer += delta
	if _recordatorio_nequi_timer >= 240.0: # Recordatorio cada 4 minutos si sigue pendiente
		_recordatorio_nequi_timer = 0.0
		var dia_actual: int = _obtener_dia_real_actual()
		var ultimo_pago: int = int(nequi_loan_state.get("ultimo_dia_pago", -1))
		var mora_actual: int = int(nequi_loan_state.get("dias_mora_actuales", 0))
		var valor_cuota: float = float(nequi_loan_state.get("cuota_diaria", 10000.0))
		if ultimo_pago < dia_actual or mora_actual > 0:
			notificar("🔔 Banco: Cuota diaria pendiente (%s). Evita acumular días de mora." % _formatear_pesos_colombianos(valor_cuota), "info")

func _load_bank_config() -> void:
	var cfg = ConfigFile.new()
	if cfg.load("user://banco_nt.cfg") == OK:
		bank_investment_balance = float(cfg.get_value("banco", "inversion", 0.0))
		bank_loan_balance = float(cfg.get_value("banco", "prestamo", 0.0))
		bank_equipped_card = str(cfg.get_value("banco", "equipped_card", "clasica"))
		var purchased = cfg.get_value("banco", "purchased_cards", ["clasica"])
		if purchased is Array:
			bank_purchased_cards = purchased
		var hist = cfg.get_value("banco", "historial", [])
		if hist is Array and not hist.is_empty():
			bank_transactions = hist
		var saved_loan = cfg.get_value("banco", "nequi_loan_state", {})
		if typeof(saved_loan) == TYPE_DICTIONARY and not saved_loan.is_empty():
			for k in saved_loan.keys():
				nequi_loan_state[k] = saved_loan[k]
			bank_loan_balance = float(nequi_loan_state.get("saldo_pendiente", 0.0))

func _save_bank_config() -> void:
	var cfg = ConfigFile.new()
	nequi_loan_state["saldo_pendiente"] = bank_loan_balance
	cfg.set_value("banco", "inversion", bank_investment_balance)
	cfg.set_value("banco", "prestamo", bank_loan_balance)
	cfg.set_value("banco", "equipped_card", bank_equipped_card)
	cfg.set_value("banco", "purchased_cards", bank_purchased_cards)
	cfg.set_value("banco", "historial", bank_transactions)
	cfg.set_value("banco", "nequi_loan_state", nequi_loan_state)
	cfg.save("user://banco_nt.cfg")

# ═════════════════════════════════════════════════════════════════════════════
#  APP: NEQUI BANCO — DISEÑO AZUL Y BLANCO CON PRÉSTAMOS POR DÍAS REALES
# ═════════════════════════════════════════════════════════════════════════════
func _setup_app_bank(_parent: Control) -> void:
	if not app_container_bank:
		return
	_load_bank_config()
	_verificar_mora_y_recordatorio_nequi(false)

	var bg_panel = app_container_bank.get_node_or_null("BGPanel") as Panel
	if not bg_panel:
		bg_panel = Panel.new()
		bg_panel.name = "BGPanel"
		bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		app_container_bank.add_child(bg_panel)
		app_container_bank.move_child(bg_panel, 0)

	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = NEQUI_BG_LIGHT
	bg_style.corner_radius_top_left = 20; bg_style.corner_radius_top_right = 20
	bg_style.corner_radius_bottom_left = 20; bg_style.corner_radius_bottom_right = 20
	bg_panel.add_theme_stylebox_override("panel", bg_style)

	var root = app_container_bank.get_node_or_null("RootVBox") as VBoxContainer
	if not root:
		root = VBoxContainer.new()
		root.name = "RootVBox"
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_theme_constant_override("separation", 0)
		app_container_bank.add_child(root)

	var header = root.get_node_or_null("Header") as MarginContainer
	if not header:
		header = MarginContainer.new()
		header.name = "Header"
		header.custom_minimum_size = Vector2(0, 62)
		root.add_child(header)

	var header_hbox = header.get_node_or_null("HBox") as HBoxContainer
	if not header_hbox:
		header_hbox = HBoxContainer.new()
		header_hbox.name = "HBox"
		header.add_child(header_hbox)

	var back = header_hbox.get_node_or_null("BackButton") as Button
	if back:
		back.visible = true
		back.text = "⬅ Inicio"
		back.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
		for conn in back.pressed.get_connections():
			back.pressed.disconnect(conn["callable"])
		back.pressed.connect(func(): _switch_app("home"))

	var title_lbl = header_hbox.get_node_or_null("TitleLabel") as Label
	if not title_lbl:
		title_lbl = Label.new()
		title_lbl.name = "TitleLabel"
		header_hbox.add_child(title_lbl)

	title_lbl.text = "BANCO 💳"
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)

	header.add_theme_constant_override("margin_top", 14)
	header.add_theme_constant_override("margin_bottom", 6)
	header.add_theme_constant_override("margin_left", 20)
	header.add_theme_constant_override("margin_right", 20)

	var content_margin = root.get_node_or_null("ContentMargin") as MarginContainer
	if not content_margin:
		content_margin = MarginContainer.new()
		content_margin.name = "ContentMargin"
		content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(content_margin)

	var old_content_vbox = content_margin.get_node_or_null("ContentVBox") as VBoxContainer
	if old_content_vbox:
		old_content_vbox.visible = false

	content_margin.add_theme_constant_override("margin_left", 20)
	content_margin.add_theme_constant_override("margin_right", 20)
	content_margin.add_theme_constant_override("margin_top", 6)
	content_margin.add_theme_constant_override("margin_bottom", 16)

	var main_hbox = content_margin.get_node_or_null("MainHBox") as HBoxContainer
	if not main_hbox:
		main_hbox = HBoxContainer.new()
		main_hbox.name = "MainHBox"
		main_hbox.add_theme_constant_override("separation", 20)
		main_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content_margin.add_child(main_hbox)

	var left_vbox = main_hbox.get_node_or_null("LeftVBox") as VBoxContainer
	if not left_vbox:
		left_vbox = VBoxContainer.new()
		left_vbox.name = "LeftVBox"
		left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_vbox.size_flags_stretch_ratio = 0.90
		left_vbox.add_theme_constant_override("separation", 12)
		main_hbox.add_child(left_vbox)

	for child in left_vbox.get_children():
		child.queue_free()

	# 1. Tarjeta Principal Nequi Dark Glass
	var card = PanelContainer.new()
	card.name = "NequiBlueCard"
	card.custom_minimum_size = Vector2(0, 235)

	var card_st = StyleBoxFlat.new()
	card_st.bg_color = Color(0.08, 0.12, 0.18, 0.92)
	card_st.corner_radius_top_left = 12; card_st.corner_radius_top_right = 12
	card_st.corner_radius_bottom_left = 12; card_st.corner_radius_bottom_right = 12
	card_st.border_width_left = 1; card_st.border_width_top = 1
	card_st.border_width_right = 1; card_st.border_width_bottom = 2
	card_st.border_color = Color(0.20, 0.60, 1.00, 0.60)
	card_st.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	card_st.shadow_size = 12
	card_st.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", card_st)

	var card_m = MarginContainer.new()
	card_m.add_theme_constant_override("margin_left", 20)
	card_m.add_theme_constant_override("margin_right", 20)
	card_m.add_theme_constant_override("margin_top", 16)
	card_m.add_theme_constant_override("margin_bottom", 16)
	card.add_child(card_m)

	var cvbox = VBoxContainer.new()
	cvbox.add_theme_constant_override("separation", 8)
	card_m.add_child(cvbox)

	var c_hdr = HBoxContainer.new()
	var c_title = Label.new()
	c_title.text = "CUENTA BANCO CONDUCTOR"
	c_title.add_theme_font_size_override("font_size", 16)
	c_title.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	c_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var c_num = Label.new()
	c_num.text = "ACTIVA ••92"
	c_num.add_theme_font_size_override("font_size", 14)
	c_num.add_theme_color_override("font_color", Color.WHITE)
	c_hdr.add_child(c_title); c_hdr.add_child(c_num)
	cvbox.add_child(c_hdr)

	var m_lbl_title = Label.new()
	m_lbl_title.text = "DISPONIBLE"
	m_lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m_lbl_title.add_theme_font_size_override("font_size", 14)
	m_lbl_title.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	cvbox.add_child(m_lbl_title)

	bank_money_label = Label.new()
	bank_money_label.name = "MoneyLabel"
	bank_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bank_money_label.add_theme_font_size_override("font_size", 54)
	bank_money_label.add_theme_color_override("font_color", Color.WHITE)
	cvbox.add_child(bank_money_label)

	var e_hdr = HBoxContainer.new()
	e_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	bank_emeralds_label = Label.new()
	bank_emeralds_label.name = "EmeraldsLabel"
	bank_emeralds_label.add_theme_font_size_override("font_size", 16)
	bank_emeralds_label.add_theme_color_override("font_color", Color(0.90, 0.96, 1.0))
	e_hdr.add_child(bank_emeralds_label)
	cvbox.add_child(e_hdr)

	left_vbox.add_child(card)

	# 2. Panel Blanco de Situación Financiera (Score, Cupo, Deuda y Mora)
	var metrics_panel = PanelContainer.new()
	metrics_panel.name = "MetricsPanel"
	var met_st = StyleBoxFlat.new()
	met_st.bg_color = NEQUI_CARD_WHITE
	met_st.corner_radius_top_left = 16; met_st.corner_radius_top_right = 16
	met_st.corner_radius_bottom_left = 16; met_st.corner_radius_bottom_right = 16
	met_st.border_width_left = 1; met_st.border_width_top = 1
	met_st.border_width_right = 1; met_st.border_width_bottom = 1
	met_st.border_color = NEQUI_BORDER_SOFT
	metrics_panel.add_theme_stylebox_override("panel", met_st)

	var met_m = MarginContainer.new()
	met_m.add_theme_constant_override("margin_left", 16); met_m.add_theme_constant_override("margin_right", 16)
	met_m.add_theme_constant_override("margin_top", 12); met_m.add_theme_constant_override("margin_bottom", 12)
	metrics_panel.add_child(met_m)

	var met_grid = GridContainer.new()
	met_grid.columns = 2
	met_grid.add_theme_constant_override("h_separation", 16)
	met_grid.add_theme_constant_override("v_separation", 10)
	met_m.add_child(met_grid)

	# Box Deuda Activa
	var loan_v = VBoxContainer.new()
	loan_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var loan_t = Label.new(); loan_t.text = "💳 DEUDA PRÉSTAMO"; loan_t.add_theme_font_size_override("font_size", 12); loan_t.add_theme_color_override("font_color", NEQUI_TEXT_MUTED)
	bank_loan_label = Label.new()
	bank_loan_label.add_theme_font_size_override("font_size", 22)
	bank_loan_label.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	loan_v.add_child(loan_t); loan_v.add_child(bank_loan_label)
	met_grid.add_child(loan_v)

	# Box Cupo Disponible
	var cupo_v = VBoxContainer.new()
	cupo_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cupo_t = Label.new(); cupo_t.text = "🏦 CUPO APROBADO"; cupo_t.add_theme_font_size_override("font_size", 12); cupo_t.add_theme_color_override("font_color", NEQUI_TEXT_MUTED)
	_bank_cupo_label = Label.new()
	_bank_cupo_label.add_theme_font_size_override("font_size", 22)
	_bank_cupo_label.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
	cupo_v.add_child(cupo_t); cupo_v.add_child(_bank_cupo_label)
	met_grid.add_child(cupo_v)

	# Box Score Financiero
	var score_v = VBoxContainer.new()
	score_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var score_t = Label.new(); score_t.text = "📈 SCORE FINANCIERO"; score_t.add_theme_font_size_override("font_size", 12); score_t.add_theme_color_override("font_color", NEQUI_TEXT_MUTED)
	_bank_score_label = Label.new()
	_bank_score_label.add_theme_font_size_override("font_size", 18)
	_bank_score_label.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
	score_v.add_child(score_t); score_v.add_child(_bank_score_label)
	met_grid.add_child(score_v)

	# Box Días de Mora
	var mora_v = VBoxContainer.new()
	mora_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mora_t = Label.new(); mora_t.text = "⏰ ESTADO DE MORA"; mora_t.add_theme_font_size_override("font_size", 12); mora_t.add_theme_color_override("font_color", NEQUI_TEXT_MUTED)
	_bank_mora_label = Label.new()
	_bank_mora_label.add_theme_font_size_override("font_size", 18)
	_bank_mora_label.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
	mora_v.add_child(mora_t); mora_v.add_child(_bank_mora_label)
	met_grid.add_child(mora_v)

	left_vbox.add_child(metrics_panel)

	# 3. Tarjeta Blanca de Recordatorios y Salud Financiera
	var info_panel = PanelContainer.new()
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var info_st = StyleBoxFlat.new()
	info_st.bg_color = NEQUI_CARD_WHITE
	info_st.corner_radius_top_left = 16; info_st.corner_radius_top_right = 16
	info_st.corner_radius_bottom_left = 16; info_st.corner_radius_bottom_right = 16
	info_st.border_width_left = 2; info_st.border_width_top = 2
	info_st.border_width_right = 2; info_st.border_width_bottom = 2
	info_st.border_color = NEQUI_BLUE_ACCENT
	info_panel.add_theme_stylebox_override("panel", info_st)

	var info_m = MarginContainer.new()
	info_m.add_theme_constant_override("margin_left", 16); info_m.add_theme_constant_override("margin_right", 16)
	info_m.add_theme_constant_override("margin_top", 12); info_m.add_theme_constant_override("margin_bottom", 12)
	info_panel.add_child(info_m)

	var info_v = VBoxContainer.new()
	info_v.add_theme_constant_override("separation", 8)
	info_m.add_child(info_v)

	var info_hdr = Label.new()
	info_hdr.text = "🔔 RECORDATORIO DE PAGOS DIARIOS"
	info_hdr.add_theme_font_size_override("font_size", 15)
	info_hdr.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
	info_v.add_child(info_hdr)

	var info_txt = Label.new()
	info_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_txt.add_theme_font_size_override("font_size", 13)
	info_txt.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
	if nequi_loan_state.get("activo", false):
		var c_diaria: float = float(nequi_loan_state.get("cuota_diaria", 0.0))
		var pagadas: int = int(nequi_loan_state.get("cuotas_pagadas", 0))
		var plazo_tot: int = int(nequi_loan_state.get("plazo_dias", 10))
		info_txt.text = "Préstamo activo: Cuota diaria de %s (%d/%d días reales pagados). Paga a tiempo cada día real para subir tu cupo." % [_formatear_pesos_colombianos(c_diaria), pagadas, plazo_tot]
	else:
		info_txt.text = "No tienes cuotas pendientes hoy. Pide un Préstamo de Libre Inversión y págalo por días reales para subir tu Score Financiero."
	info_v.add_child(info_txt)

	left_vbox.add_child(info_panel)

	# ─── COLUMNA DERECHA: NAVEGACIÓN AZUL Y BLANCO ───
	var right_vbox = main_hbox.get_node_or_null("RightVBox") as VBoxContainer
	if not right_vbox:
		right_vbox = VBoxContainer.new()
		right_vbox.name = "RightVBox"
		right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_vbox.size_flags_stretch_ratio = 1.10
		right_vbox.add_theme_constant_override("separation", 12)
		main_hbox.add_child(right_vbox)

	var nav_capsule = right_vbox.get_node_or_null("NavCapsule") as PanelContainer
	if nav_capsule:
		nav_capsule.queue_free()

	nav_capsule = PanelContainer.new()
	nav_capsule.name = "NavCapsule"
	var cap_st = StyleBoxFlat.new()
	cap_st.bg_color = NEQUI_CARD_WHITE
	cap_st.border_width_left = 1; cap_st.border_width_top = 1
	cap_st.border_width_right = 1; cap_st.border_width_bottom = 1
	cap_st.border_color = NEQUI_BORDER_SOFT
	cap_st.corner_radius_top_left = 14; cap_st.corner_radius_top_right = 14
	cap_st.corner_radius_bottom_left = 14; cap_st.corner_radius_bottom_right = 14
	nav_capsule.add_theme_stylebox_override("panel", cap_st)

	var cap_margin = MarginContainer.new()
	cap_margin.add_theme_constant_override("margin_left", 6); cap_margin.add_theme_constant_override("margin_right", 6)
	cap_margin.add_theme_constant_override("margin_top", 6); cap_margin.add_theme_constant_override("margin_bottom", 6)
	nav_capsule.add_child(cap_margin)

	bank_nav_hbox = HBoxContainer.new()
	bank_nav_hbox.name = "NavHBox"
	bank_nav_hbox.add_theme_constant_override("separation", 6)
	cap_margin.add_child(bank_nav_hbox)

	var tabs = [
		["PRÉSTAMOS", "prestamo"],
		["MOVIMIENTOS", "historial"],
		["MEJORA FINANCIERA", "inversion"],
		["CANJE", "cambio"]
	]

	for t in tabs:
		var btn = Button.new()
		btn.name = "Tab_" + t[1]
		btn.text = t[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		btn.add_theme_font_size_override("font_size", 15)
		var tab_id = str(t[1])
		btn.pressed.connect(func(): _switch_bank_tab(tab_id))
		bank_nav_hbox.add_child(btn)

	right_vbox.add_child(nav_capsule)
	right_vbox.move_child(nav_capsule, 0)

	bank_interactive_container = right_vbox.get_node_or_null("InteractiveMargin") as MarginContainer
	if not bank_interactive_container:
		bank_interactive_container = MarginContainer.new()
		bank_interactive_container.name = "InteractiveMargin"
		bank_interactive_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right_vbox.add_child(bank_interactive_container)

	if bank_active_tab == "" or bank_active_tab == "inversion":
		bank_active_tab = "prestamo"
	_update_bank_display()
	_switch_bank_tab(bank_active_tab)

	if _font:
		_apply_font_recursive(app_container_bank)

func _switch_bank_tab(tab_name: String) -> void:
	bank_active_tab = tab_name

	if is_instance_valid(bank_nav_hbox):
		for child in bank_nav_hbox.get_children():
			if child is Button:
				var is_active = child.name == ("Tab_" + tab_name)
				var st = StyleBoxFlat.new()
				st.corner_radius_top_left = 10; st.corner_radius_top_right = 10
				st.corner_radius_bottom_left = 10; st.corner_radius_bottom_right = 10
				if is_active:
					st.bg_color = Color(0.18, 0.20, 0.24, 0.94)
					st.border_width_left = 1; st.border_width_top = 1
					st.border_width_right = 1; st.border_width_bottom = 2
					st.border_color = C_AMBER
					child.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
				else:
					st.bg_color = Color.TRANSPARENT
					child.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76, 0.90))
				child.add_theme_stylebox_override("normal", st)
				child.add_theme_stylebox_override("hover", st)
				child.add_theme_stylebox_override("pressed", st)
				child.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	if is_instance_valid(bank_interactive_container):
		for c in bank_interactive_container.get_children():
			c.queue_free()

		var panel = PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var p_st = StyleBoxFlat.new()
		p_st.bg_color = NEQUI_CARD_WHITE
		p_st.border_width_left = 1; p_st.border_width_top = 1
		p_st.border_width_right = 1; p_st.border_width_bottom = 1
		p_st.border_color = NEQUI_BORDER_SOFT
		p_st.corner_radius_top_left = 16; p_st.corner_radius_top_right = 16
		p_st.corner_radius_bottom_left = 16; p_st.corner_radius_bottom_right = 16
		panel.add_theme_stylebox_override("panel", p_st)
		bank_interactive_container.add_child(panel)

		var margin = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_right", 16)
		margin.add_theme_constant_override("margin_top", 14)
		margin.add_theme_constant_override("margin_bottom", 14)
		panel.add_child(margin)

		match tab_name:
			"prestamo":
				_build_bank_tab_prestamo(margin)
			"historial":
				_build_bank_tab_historial(margin)
			"inversion":
				_build_bank_tab_inversion(margin)
			"cambio":
				_build_bank_tab_cambio(margin)

	if _font and is_instance_valid(bank_interactive_container):
		_apply_font_recursive(bank_interactive_container)

func _build_bank_tab_prestamo(parent: Control) -> void:
	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(vbox)

	var title = Label.new()
	title.text = "💳 PRÉSTAMO DE LIBRE INVERSIÓN"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	vbox.add_child(title)

	var cupo_max: float = _calcular_cupo_maximo_nequi()

	if nequi_loan_state.get("activo", false):
		# Mostrar estado detallado del préstamo activo y botones de pago diario
		var monto_orig: float = float(nequi_loan_state.get("monto_original", 100000.0))
		var cuota_d: float = float(nequi_loan_state.get("cuota_diaria", 10000.0))
		var plazo_d: int = int(nequi_loan_state.get("plazo_dias", 10))
		var pagadas_d: int = int(nequi_loan_state.get("cuotas_pagadas", 0))
		var mora_d: int = int(nequi_loan_state.get("dias_mora_actuales", 0))

		var box_info = PanelContainer.new()
		var bi_st = StyleBoxFlat.new()
		bi_st.bg_color = NEQUI_BG_LIGHT
		bi_st.border_width_left = 2; bi_st.border_width_top = 2
		bi_st.border_width_right = 2; bi_st.border_width_bottom = 2
		bi_st.border_color = NEQUI_BLUE_PRIMARY
		bi_st.corner_radius_top_left = 12; bi_st.corner_radius_top_right = 12
		bi_st.corner_radius_bottom_left = 12; bi_st.corner_radius_bottom_right = 12
		bi_st.content_margin_left = 14; bi_st.content_margin_right = 14
		bi_st.content_margin_top = 12; bi_st.content_margin_bottom = 12
		box_info.add_theme_stylebox_override("panel", bi_st)

		var bi_vbox = VBoxContainer.new()
		bi_vbox.add_theme_constant_override("separation", 6)
		box_info.add_child(bi_vbox)

		var l1 = Label.new()
		l1.text = "Monto Prestado: %s  |  Plazo: %d días reales" % [_formatear_pesos_colombianos(monto_orig), plazo_d]
		l1.add_theme_font_size_override("font_size", 16)
		l1.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
		bi_vbox.add_child(l1)

		var l2 = Label.new()
		l2.text = "Cuota Diaria Fija: %s  |  Progreso: %d / %d cuotas pagadas" % [_formatear_pesos_colombianos(cuota_d), pagadas_d, plazo_d]
		l2.add_theme_font_size_override("font_size", 16)
		l2.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
		bi_vbox.add_child(l2)

		var l3 = Label.new()
		if mora_d > 0:
			l3.text = "⚠️ Días de mora acumulados: %d día(s). Paga hoy para no reducir tu cupo." % mora_d
			l3.add_theme_color_override("font_color", Color(0.85, 0.18, 0.22))
		else:
			l3.text = "✅ Estás al día con tus pagos diarios (0 días en mora)."
			l3.add_theme_color_override("font_color", Color(0.10, 0.62, 0.34))
		l3.add_theme_font_size_override("font_size", 15)
		bi_vbox.add_child(l3)

		vbox.add_child(box_info)

		# Botón Pagar Cuota Diaria
		var btn_cuota = Button.new()
		btn_cuota.text = "💳 PAGAR CUOTA DIARIA (%s)" % _formatear_pesos_colombianos(cuota_d)
		btn_cuota.custom_minimum_size = Vector2(0, 56)
		btn_cuota.add_theme_font_size_override("font_size", 19)
		btn_cuota.add_theme_color_override("font_color", Color.WHITE)
		var st_c = StyleBoxFlat.new()
		st_c.bg_color = NEQUI_BLUE_PRIMARY
		st_c.corner_radius_top_left = 12; st_c.corner_radius_top_right = 12
		st_c.corner_radius_bottom_left = 12; st_c.corner_radius_bottom_right = 12
		btn_cuota.add_theme_stylebox_override("normal", st_c)
		btn_cuota.pressed.connect(func(): _pagar_cuota_diaria_nequi())
		vbox.add_child(btn_cuota)

		# Botón Pagar Deuda Total
		var btn_total = Button.new()
		btn_total.text = "✅ LIQUIDAR DEUDA TOTAL (%s)" % _formatear_pesos_colombianos(bank_loan_balance)
		btn_total.custom_minimum_size = Vector2(0, 50)
		btn_total.add_theme_font_size_override("font_size", 17)
		btn_total.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
		var st_t = StyleBoxFlat.new()
		st_t.bg_color = NEQUI_BG_LIGHT
		st_t.border_width_left = 2; st_t.border_width_top = 2
		st_t.border_width_right = 2; st_t.border_width_bottom = 2
		st_t.border_color = NEQUI_BLUE_PRIMARY
		st_t.corner_radius_top_left = 12; st_t.corner_radius_top_right = 12
		st_t.corner_radius_bottom_left = 12; st_t.corner_radius_bottom_right = 12
		btn_total.add_theme_stylebox_override("normal", st_t)
		btn_total.pressed.connect(func(): _pagar_totalidad_prestamo_nequi())
		vbox.add_child(btn_total)
	else:
		# Selector de Plazo en Días Reales (5, 10, 15, 30 días)
		var lbl_plazo = Label.new()
		lbl_plazo.text = "1. Selecciona el plazo de pago (en días reales):"
		lbl_plazo.add_theme_font_size_override("font_size", 16)
		lbl_plazo.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
		vbox.add_child(lbl_plazo)

		var hbox_plazos = HBoxContainer.new()
		hbox_plazos.add_theme_constant_override("separation", 8)
		vbox.add_child(hbox_plazos)

		for d_opt in [5, 10, 15, 30]:
			var b_plazo = Button.new()
			b_plazo.text = "%d Días" % d_opt
			b_plazo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_plazo.custom_minimum_size = Vector2(0, 42)
			b_plazo.add_theme_font_size_override("font_size", 15)
			var st_p = StyleBoxFlat.new()
			st_p.corner_radius_top_left = 10; st_p.corner_radius_top_right = 10
			st_p.corner_radius_bottom_left = 10; st_p.corner_radius_bottom_right = 10
			if _plazo_seleccionado_dias == d_opt:
				st_p.bg_color = NEQUI_BLUE_PRIMARY
				b_plazo.add_theme_color_override("font_color", Color.WHITE)
			else:
				st_p.bg_color = NEQUI_BG_LIGHT
				st_p.border_width_left = 1; st_p.border_width_top = 1
				st_p.border_width_right = 1; st_p.border_width_bottom = 1
				st_p.border_color = NEQUI_BORDER_SOFT
				b_plazo.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
			b_plazo.add_theme_stylebox_override("normal", st_p)
			var d_val = d_opt
			b_plazo.pressed.connect(func():
				_plazo_seleccionado_dias = d_val
				_switch_bank_tab("prestamo")
			)
			hbox_plazos.add_child(b_plazo)

		var lbl_monto = Label.new()
		lbl_monto.text = "2. Elige el monto a desembolsar (Cupo máximo actual: %s):" % _formatear_pesos_colombianos(cupo_max)
		lbl_monto.add_theme_font_size_override("font_size", 16)
		lbl_monto.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
		vbox.add_child(lbl_monto)

		var montos_candidatos: Array[float] = [50000.0, 100000.0, 250000.0, 500000.0, 1000000.0, 2500000.0]
		for m_val in montos_candidatos:
			if m_val > cupo_max and m_val > 100000.0:
				continue
			var habilitado: bool = (m_val <= cupo_max)
			var cuota_calc: float = round(m_val / float(_plazo_seleccionado_dias))
			var btn = Button.new()
			btn.disabled = not habilitado
			btn.text = "Pedir %s  ➔  Cuota: %s / día (%d días)" % [
				_formatear_pesos_colombianos(m_val),
				_formatear_pesos_colombianos(cuota_calc),
				_plazo_seleccionado_dias
			]
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 52)
			btn.add_theme_font_size_override("font_size", 17)
			btn.add_theme_color_override("font_color", Color.WHITE if habilitado else NEQUI_TEXT_MUTED)

			var st = StyleBoxFlat.new()
			st.bg_color = NEQUI_BLUE_PRIMARY if habilitado else NEQUI_BG_LIGHT
			st.corner_radius_top_left = 12; st.corner_radius_top_right = 12
			st.corner_radius_bottom_left = 12; st.corner_radius_bottom_right = 12
			btn.add_theme_stylebox_override("normal", st)

			var monto_elegido = m_val
			btn.pressed.connect(func():
				_solicitar_prestamo_nequi(monto_elegido, _plazo_seleccionado_dias)
			)
			vbox.add_child(btn)

func _solicitar_prestamo_nequi(monto: float, dias: int) -> void:
	if nequi_loan_state.get("activo", false) or bank_loan_balance > 0.0:
		notificar("Ya tienes un préstamo activo en curso.", "alerta")
		return

	var cupo: float = _calcular_cupo_maximo_nequi()
	if monto > cupo:
		notificar("El monto supera tu cupo disponible actual (%s)." % _formatear_pesos_colombianos(cupo), "alerta")
		return

	var cuota_d: float = round(monto / float(max(dias, 1)))
	var hoy: int = _obtener_dia_real_actual()

	nequi_loan_state["activo"] = true
	nequi_loan_state["monto_original"] = monto
	nequi_loan_state["saldo_pendiente"] = monto
	nequi_loan_state["plazo_dias"] = dias
	nequi_loan_state["cuota_diaria"] = cuota_d
	nequi_loan_state["cuotas_pagadas"] = 0
	nequi_loan_state["dia_real_inicio"] = hoy
	nequi_loan_state["ultimo_dia_pago"] = -1
	nequi_loan_state["ultimo_dia_evaluado"] = hoy
	nequi_loan_state["dias_mora_actuales"] = 0

	bank_loan_balance = monto
	if DatosUsuario:
		DatosUsuario.dinero += monto
		if DatosUsuario.has_method("save_local"):
			DatosUsuario.save_local()

	registrar_movimiento_nequi("in", "Desembolso Libre Inversión (%d días)" % dias, monto)
	_setup_app_bank(null)
	notificar("¡Desembolso exitoso de %s! Cuota diaria: %s durante %d días." % [
		_formatear_pesos_colombianos(monto),
		_formatear_pesos_colombianos(cuota_d),
		dias
	], "exito")

func _pagar_cuota_diaria_nequi() -> void:
	if not nequi_loan_state.get("activo", false) or bank_loan_balance <= 0.0:
		notificar("No tienes cuotas pendientes.", "info")
		return

	var cuota_d: float = minf(float(nequi_loan_state.get("cuota_diaria", 10000.0)), bank_loan_balance)
	if not DatosUsuario or DatosUsuario.dinero < cuota_d:
		notificar("Saldo insuficiente en tu cuenta para pagar la cuota de %s." % _formatear_pesos_colombianos(cuota_d), "alerta")
		return

	DatosUsuario.dinero -= cuota_d
	bank_loan_balance = maxf(0.0, bank_loan_balance - cuota_d)
	nequi_loan_state["saldo_pendiente"] = bank_loan_balance
	nequi_loan_state["cuotas_pagadas"] = int(nequi_loan_state.get("cuotas_pagadas", 0)) + 1
	nequi_loan_state["ultimo_dia_pago"] = _obtener_dia_real_actual()

	# Si tenía días de mora actuales, cada cuota pagada descuenta mora y mejora el score
	var mora_act: int = int(nequi_loan_state.get("dias_mora_actuales", 0))
	if mora_act > 0:
		nequi_loan_state["dias_mora_actuales"] = max(0, mora_act - 1)
	nequi_loan_state["score_financiero"] = clampi(int(nequi_loan_state.get("score_financiero", 550)) + 18, 300, 850)

	if bank_loan_balance <= 1.0 or int(nequi_loan_state.get("cuotas_pagadas", 0)) >= int(nequi_loan_state.get("plazo_dias", 10)):
		bank_loan_balance = 0.0
		nequi_loan_state["activo"] = false
		nequi_loan_state["saldo_pendiente"] = 0.0
		nequi_loan_state["dias_mora_actuales"] = 0
		nequi_loan_state["score_financiero"] = clampi(int(nequi_loan_state.get("score_financiero", 550)) + 45, 300, 850)
		notificar("🎉 ¡Préstamo pagado por completo! Tu Score Financiero y cupo han subido.", "exito")
	else:
		notificar("✅ Cuota diaria pagada (%s). ¡Tu historial financiero mejora!" % _formatear_pesos_colombianos(cuota_d), "exito")

	if DatosUsuario.has_method("save_local"):
		DatosUsuario.save_local()
	registrar_movimiento_nequi("out", "Pago Cuota Diaria Préstamo", cuota_d)
	_setup_app_bank(null)

func _pagar_totalidad_prestamo_nequi() -> void:
	if not nequi_loan_state.get("activo", false) or bank_loan_balance <= 0.0:
		return
	if not DatosUsuario or DatosUsuario.dinero < bank_loan_balance:
		notificar("No tienes saldo suficiente para liquidar %s." % _formatear_pesos_colombianos(bank_loan_balance), "alerta")
		return

	var total_pagado: float = bank_loan_balance
	DatosUsuario.dinero -= total_pagado
	bank_loan_balance = 0.0
	nequi_loan_state["activo"] = false
	nequi_loan_state["saldo_pendiente"] = 0.0
	nequi_loan_state["dias_mora_actuales"] = 0
	nequi_loan_state["score_financiero"] = clampi(int(nequi_loan_state.get("score_financiero", 550)) + 60, 300, 850)

	if DatosUsuario.has_method("save_local"):
		DatosUsuario.save_local()
	registrar_movimiento_nequi("out", "Liquidación Total de Préstamo", total_pagado)
	_setup_app_bank(null)
	notificar("🎉 ¡Liquidaste la totalidad de tu préstamo! Cupo crediticio ampliado.", "exito")

func _build_bank_tab_inversion(parent: Control) -> void:
	# Pestaña de Mejoramiento de la Situación Financiera y Bolsillo de Ahorro
	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(vbox)

	var title = Label.new()
	title.text = "📈 MEJORAMIENTO DE SITUACIÓN FINANCIERA"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	vbox.add_child(title)

	var score_act: int = int(nequi_loan_state.get("score_financiero", 550))
	var mora_hist: int = int(nequi_loan_state.get("dias_mora_historicos", 0))
	var cupo_act: float = _calcular_cupo_maximo_nequi()

	var desc = Label.new()
	desc.text = "Score actual: %d / 850 pts  |  Días de mora históricos: %d  |  Cupo actual: %s
Limpia tu historial de mora o ahorra en tu Colchón Financiero para desbloquear préstamos de hasta $ 3.500.000." % [
		score_act, mora_hist, _formatear_pesos_colombianos(cupo_act)
	]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
	vbox.add_child(desc)

	# Botón de Saneamiento de Mora (Rehabilitación Financiera)
	var btn_sanear = Button.new()
	var costo_saneamiento: float = maxf(float(mora_hist) * 15000.0, 25000.0)
	btn_sanear.text = "🛡️ Plan de Rehabilitación Crediticia (%s)" % _formatear_pesos_colombianos(costo_saneamiento)
	btn_sanear.custom_minimum_size = Vector2(0, 52)
	btn_sanear.add_theme_font_size_override("font_size", 17)
	btn_sanear.add_theme_color_override("font_color", Color.WHITE)
	var st_s = StyleBoxFlat.new()
	st_s.bg_color = NEQUI_BLUE_PRIMARY
	st_s.corner_radius_top_left = 12; st_s.corner_radius_top_right = 12
	st_s.corner_radius_bottom_left = 12; st_s.corner_radius_bottom_right = 12
	btn_sanear.add_theme_stylebox_override("normal", st_s)
	btn_sanear.pressed.connect(func():
		if not DatosUsuario or DatosUsuario.dinero < costo_saneamiento:
			notificar("Necesitas %s para ejecutar el plan de saneamiento." % _formatear_pesos_colombianos(costo_saneamiento), "alerta")
			return
		DatosUsuario.dinero -= costo_saneamiento
		nequi_loan_state["dias_mora_historicos"] = 0
		nequi_loan_state["dias_mora_actuales"] = 0
		nequi_loan_state["score_financiero"] = clampi(int(nequi_loan_state.get("score_financiero", 550)) + 85, 300, 850)
		if DatosUsuario.has_method("save_local"):
			DatosUsuario.save_local()
		registrar_movimiento_nequi("out", "Plan de Mejoramiento Financiero", costo_saneamiento)
		_setup_app_bank(null)
		_switch_bank_tab("inversion")
		notificar("¡Historial de mora saneado! Tu Score y cupo crediticio han subido.", "exito")
	)
	vbox.add_child(btn_sanear)

	# Colchón de Ahorro Banco
	var lbl_colchon = Label.new()
	lbl_colchon.text = "💰 Colchón de Ahorro Banco: %s" % _formatear_pesos_colombianos(bank_investment_balance)
	lbl_colchon.add_theme_font_size_override("font_size", 17)
	lbl_colchon.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	vbox.add_child(lbl_colchon)

	var btn_ahorrar = Button.new()
	btn_ahorrar.text = "➕ Guardar $ 50.000 en el Colchón (+20 Score)"
	btn_ahorrar.custom_minimum_size = Vector2(0, 48)
	btn_ahorrar.add_theme_font_size_override("font_size", 16)
	btn_ahorrar.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
	var st_a = StyleBoxFlat.new()
	st_a.bg_color = NEQUI_BG_LIGHT
	st_a.border_width_left = 1; st_a.border_width_top = 1
	st_a.border_width_right = 1; st_a.border_width_bottom = 1
	st_a.border_color = NEQUI_BLUE_PRIMARY
	st_a.corner_radius_top_left = 10; st_a.corner_radius_top_right = 10
	st_a.corner_radius_bottom_left = 10; st_a.corner_radius_bottom_right = 10
	btn_ahorrar.add_theme_stylebox_override("normal", st_a)
	btn_ahorrar.pressed.connect(func():
		if DatosUsuario and DatosUsuario.dinero >= 50000.0:
			DatosUsuario.dinero -= 50000.0
			bank_investment_balance += 50000.0
			nequi_loan_state["score_financiero"] = clampi(int(nequi_loan_state.get("score_financiero", 550)) + 20, 300, 850)
			if DatosUsuario.has_method("save_local"):
				DatosUsuario.save_local()
			registrar_movimiento_nequi("out", "Depósito a Colchón Banco", 50000.0)
			_setup_app_bank(null)
			_switch_bank_tab("inversion")
			notificar("Guardaste $ 50.000 en tu Colchón (+20 pts de Score).", "exito")
		else:
			notificar("Saldo insuficiente para guardar en el Colchón.", "alerta")
	)
	vbox.add_child(btn_ahorrar)

	if bank_investment_balance > 0.0:
		var btn_retirar = Button.new()
		btn_retirar.text = "↩️ Retirar Todo del Colchón (%s)" % _formatear_pesos_colombianos(bank_investment_balance)
		btn_retirar.custom_minimum_size = Vector2(0, 46)
		btn_retirar.add_theme_font_size_override("font_size", 15)
		btn_retirar.add_theme_color_override("font_color", Color.WHITE)
		btn_retirar.add_theme_stylebox_override("normal", st_s)
		btn_retirar.pressed.connect(func():
			var monto_ret = bank_investment_balance
			bank_investment_balance = 0.0
			if DatosUsuario:
				DatosUsuario.dinero += monto_ret
				if DatosUsuario.has_method("save_local"):
					DatosUsuario.save_local()
			registrar_movimiento_nequi("in", "Retiro desde Colchón Banco", monto_ret)
			_setup_app_bank(null)
			_switch_bank_tab("inversion")
			notificar("Retiraste %s a tu saldo disponible." % _formatear_pesos_colombianos(monto_ret), "exito")
		)
		vbox.add_child(btn_retirar)

func _build_bank_tab_cambio(parent: Control) -> void:
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	parent.add_child(vbox)

	var title = Label.new()
	title.text = "💎 CANJE DE ESMERALDAS A SALDO BANCO"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	vbox.add_child(title)

	var packs = [
		[1, 25000.0, "💎 1 Esmeralda  ➔  $ 25.000"],
		[5, 140000.0, "💎 5 Esmeraldas  ➔  $ 140.000"],
		[15, 450000.0, "💎 15 Esmeraldas  ➔  $ 450.000"]
	]
	for pk in packs:
		var b = Button.new()
		b.text = pk[2]
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", Color.WHITE)
		var st = StyleBoxFlat.new()
		st.bg_color = NEQUI_BLUE_PRIMARY
		st.corner_radius_top_left = 12; st.corner_radius_top_right = 12
		st.corner_radius_bottom_left = 12; st.corner_radius_bottom_right = 12
		b.add_theme_stylebox_override("normal", st)
		var req_e: int = pk[0]
		var recomp: float = pk[1]
		b.pressed.connect(func():
			if DatosUsuario and DatosUsuario.esmeraldas >= req_e:
				DatosUsuario.esmeraldas -= req_e
				DatosUsuario.dinero += recomp
				if DatosUsuario.has_method("save_local"):
					DatosUsuario.save_local()
				registrar_movimiento_nequi("in", "Canje de %d Esmeralda(s)" % req_e, recomp)
				_update_bank_display()
				notificar("¡Canje exitoso! Se abonaron %s a tu cuenta." % _formatear_pesos_colombianos(recomp), "exito")
			else:
				notificar("No tienes suficientes Esmeraldas para este canje.", "alerta")
		)
		vbox.add_child(b)

func _build_bank_tab_historial(parent: Control) -> void:
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	parent.add_child(vbox)

	var title = Label.new()
	title.text = "📜 MOVIMIENTOS Y TRANSACCIONES"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	vbox.add_child(title)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var h_vbox = VBoxContainer.new()
	h_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(h_vbox)

	for item in bank_transactions:
		var card_p = PanelContainer.new()
		var card_st = StyleBoxFlat.new()
		card_st.bg_color = NEQUI_BG_LIGHT
		card_st.border_width_left = 1; card_st.border_width_top = 1
		card_st.border_width_right = 1; card_st.border_width_bottom = 1
		card_st.border_color = NEQUI_BORDER_SOFT
		card_st.corner_radius_top_left = 10; card_st.corner_radius_top_right = 10
		card_st.corner_radius_bottom_left = 10; card_st.corner_radius_bottom_right = 10
		card_p.add_theme_stylebox_override("panel", card_st)

		var card_m = MarginContainer.new()
		card_m.add_theme_constant_override("margin_left", 14)
		card_m.add_theme_constant_override("margin_right", 14)
		card_m.add_theme_constant_override("margin_top", 8)
		card_m.add_theme_constant_override("margin_bottom", 8)
		card_p.add_child(card_m)

		var row_h = HBoxContainer.new()
		card_m.add_child(row_h)

		var is_in: bool = (item.get("type", "in") == "in")
		var desc_lbl = Label.new()
		var fecha_str: String = str(item.get("date", ""))
		desc_lbl.text = ( "⬆️ " if is_in else "⬇️ " ) + str(item.get("desc", "Movimiento")) + ("  •  " + fecha_str if fecha_str != "" else "")
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_size_override("font_size", 16)
		desc_lbl.add_theme_color_override("font_color", NEQUI_TEXT_DARK)
		row_h.add_child(desc_lbl)

		var amt_lbl = Label.new()
		var sign_str: String = "+ " if is_in else "- "
		amt_lbl.text = sign_str + _formatear_pesos_colombianos(float(item.get("amount", 0)))
		amt_lbl.add_theme_font_size_override("font_size", 17)
		amt_lbl.add_theme_color_override("font_color", Color(0.08, 0.62, 0.32) if is_in else NEQUI_BLUE_PRIMARY)
		row_h.add_child(amt_lbl)

		h_vbox.add_child(card_p)

func _update_bank_display() -> void:
	if not Engine.is_editor_hint() and DatosUsuario:
		if bank_money_label:
			bank_money_label.text = _formatear_pesos_colombianos(DatosUsuario.dinero)
		if bank_emeralds_label:
			bank_emeralds_label.text = "💎 " + str(DatosUsuario.esmeraldas) + " Esmeraldas"

	if is_instance_valid(bank_loan_label):
		bank_loan_label.text = _formatear_pesos_colombianos(bank_loan_balance)
	if is_instance_valid(_bank_cupo_label):
		_bank_cupo_label.text = _formatear_pesos_colombianos(_calcular_cupo_maximo_nequi())
	if is_instance_valid(_bank_score_label):
		_bank_score_label.text = "%d / 850 pts" % int(nequi_loan_state.get("score_financiero", 550))
	if is_instance_valid(_bank_mora_label):
		var m_act: int = int(nequi_loan_state.get("dias_mora_actuales", 0))
		_bank_mora_label.text = ("%d día(s) en mora" % m_act) if m_act > 0 else "Al día (0 mora)"

func _formatear_pesos_colombianos(valor: float) -> String:
	var entero = int(round(absf(valor)))
	var texto = str(entero)
	var longitud = texto.length()
	var formateado = ""

	for i in range(longitud):
		var pos_desde_derecha = longitud - 1 - i
		formateado = texto[pos_desde_derecha] + formateado
		if i < longitud - 1 and (i + 1) % 3 == 0:
			formateado = "." + formateado

	return "$ " + formateado

# ═════════════════════════════════════════════════════════════════════════════
#  APP INDEPENDIENTE: FLETES NT (CARGA PESADA Y LOGÍSTICA C1 / C2 / C3)
# ═════════════════════════════════════════════════════════════════════════════
func _setup_app_fletes(_parent: Control) -> void:
	if not app_container_fletes:
		return
	for child in app_container_fletes.get_children():
		child.queue_free()

	var bg = Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_st = StyleBoxFlat.new()
	bg_st.bg_color = NEQUI_BG_LIGHT
	bg_st.corner_radius_top_left = 20; bg_st.corner_radius_top_right = 20
	bg_st.corner_radius_bottom_left = 20; bg_st.corner_radius_bottom_right = 20
	bg.add_theme_stylebox_override("panel", bg_st)
	app_container_fletes.add_child(bg)

	var root = VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 10)
	app_container_fletes.add_child(root)

	var hdr = _make_app_header("Fletes NT 🚛", NEQUI_BLUE_PRIMARY, "⬅ Inicio", func(): _switch_app("home"))
	root.add_child(hdr)

	var margin = MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 14)
	root.add_child(margin)

	var main_v = VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 10)
	margin.add_child(main_v)

	# Barra de estado de licencias del conductor (C1, C2, C3)
	var lic_bar = PanelContainer.new()
	var lb_st = StyleBoxFlat.new()
	lb_st.bg_color = NEQUI_CARD_WHITE
	lb_st.border_width_left = 1; lb_st.border_width_top = 1
	lb_st.border_width_right = 1; lb_st.border_width_bottom = 1
	lb_st.border_color = NEQUI_BORDER_SOFT
	lb_st.corner_radius_top_left = 12; lb_st.corner_radius_top_right = 12
	lb_st.corner_radius_bottom_left = 12; lb_st.corner_radius_bottom_right = 12
	lb_st.content_margin_left = 14; lb_st.content_margin_right = 14
	lb_st.content_margin_top = 8; lb_st.content_margin_bottom = 8
	lic_bar.add_theme_stylebox_override("panel", lb_st)

	var lic_h = HBoxContainer.new()
	lic_bar.add_child(lic_h)

	var du_valido := (not Engine.is_editor_hint()) and DatosUsuario != null and DatosUsuario.has_method("tiene_licencia")
	var tiene_c1: bool = DatosUsuario.tiene_licencia("C1") if du_valido else false
	var tiene_c2: bool = DatosUsuario.tiene_licencia("C2") if du_valido else false
	var tiene_c3: bool = DatosUsuario.tiene_licencia("C3") if du_valido else false

	var lic_lbl = Label.new()
	lic_lbl.text = "🪪 Tus Licencias:   [C1 Camionetas: %s]   [C2 Rígidos: %s]   [C3 Tractomula: %s]" % [
		"✅" if tiene_c1 else "🎓 Tutorial C1",
		"✅" if tiene_c2 else "🔒 Academia",
		"✅" if tiene_c3 else "🔒 Academia"
	]
	lic_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lic_lbl.add_theme_font_size_override("font_size", 15)
	lic_lbl.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	lic_h.add_child(lic_lbl)

	var btn_ref = Button.new()
	btn_ref.text = "🔄 Actualizar Bolsa"
	btn_ref.custom_minimum_size = Vector2(150, 34)
	btn_ref.add_theme_font_size_override("font_size", 14)
	btn_ref.add_theme_color_override("font_color", Color.WHITE)
	var st_r = StyleBoxFlat.new()
	st_r.bg_color = NEQUI_BLUE_PRIMARY
	st_r.corner_radius_top_left = 8; st_r.corner_radius_top_right = 8
	st_r.corner_radius_bottom_left = 8; st_r.corner_radius_bottom_right = 8
	btn_ref.add_theme_stylebox_override("normal", st_r)
	btn_ref.pressed.connect(func():
		var sf = get_tree().get_first_node_in_group("sistema_fletes") if get_tree() else null
		if not sf and SistemaFletesPesados.instance:
			sf = SistemaFletesPesados.instance
		if sf and sf.has_method("generar_bolsa_de_fletes"):
			sf.call("generar_bolsa_de_fletes")
		_setup_app_fletes(null)
	)
	lic_h.add_child(btn_ref)
	main_v.add_child(lic_bar)

	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_v.add_child(scroll)

	var list_v = VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 10)
	scroll.add_child(list_v)

	var sist_fletes = get_tree().get_first_node_in_group("sistema_fletes") if get_tree() else null
	if not sist_fletes and SistemaFletesPesados.instance:
		sist_fletes = SistemaFletesPesados.instance
	if not sist_fletes:
		sist_fletes = get_node_or_null("SistemaFletesPesados")
	if not sist_fletes:
		sist_fletes = SistemaFletesPesados.new()
		sist_fletes.name = "SistemaFletesPesados"
		add_child(sist_fletes)

	var flete_act: Dictionary = sist_fletes.obtener_flete_activo() if sist_fletes.has_method("obtener_flete_activo") else {}
	if not flete_act.is_empty():
		var act_card = _crear_tarjeta_flete_ui(flete_act, true, sist_fletes)
		list_v.add_child(act_card)

	var disponibles: Array = sist_fletes.obtener_fletes_disponibles() if sist_fletes.has_method("obtener_fletes_disponibles") else []
	for f in disponibles:
		list_v.add_child(_crear_tarjeta_flete_ui(f, false, sist_fletes))

func _crear_tarjeta_flete_ui(flete: Dictionary, es_activo: bool, gestor: Node) -> PanelContainer:
	var card = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st = StyleBoxFlat.new()
	st.bg_color = NEQUI_CARD_WHITE
	st.border_width_left = 2; st.border_width_top = 2
	st.border_width_right = 2; st.border_width_bottom = 2
	st.border_color = Color(0.12, 0.72, 0.38) if es_activo else NEQUI_BORDER_SOFT
	st.corner_radius_top_left = 14; st.corner_radius_top_right = 14
	st.corner_radius_bottom_left = 14; st.corner_radius_bottom_right = 14
	st.content_margin_left = 16; st.content_margin_right = 16
	st.content_margin_top = 12; st.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", st)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top_h = HBoxContainer.new()
	vb.add_child(top_h)

	var cat_lic: String = str(flete.get("licencia_requerida", "C3"))
	var tit = Label.new()
	tit.text = ("🟢 [EN CURSO] " if es_activo else "") + "[Lic. %s]  %s" % [cat_lic, str(flete.get("titulo", "Flete"))]
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit.add_theme_font_size_override("font_size", 18)
	tit.add_theme_color_override("font_color", NEQUI_BLUE_DEEP)
	top_h.add_child(tit)

	var pago_lbl = Label.new()
	var monto_p: float = float(flete.get("pago_cop", 2500000.0))
	pago_lbl.text = _formatear_pesos_colombianos(monto_p)
	pago_lbl.add_theme_font_size_override("font_size", 20)
	pago_lbl.add_theme_color_override("font_color", NEQUI_BLUE_PRIMARY)
	top_h.add_child(pago_lbl)

	var ruta_lbl = Label.new()
	ruta_lbl.text = "📍 Origen: %s   ➔   🏁 Destino: %s  (%.1f km)  |  %s" % [
		str(flete.get("origen_nombre", "Fusagasugá")),
		str(flete.get("destino_nombre", "Silvania")),
		float(flete.get("distancia_km", 10.0)),
		str(flete.get("remolque_requerido", "Tráiler"))
	]
	ruta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ruta_lbl.add_theme_font_size_override("font_size", 14)
	ruta_lbl.add_theme_color_override("font_color", NEQUI_TEXT_MUTED)
	vb.add_child(ruta_lbl)

	var btn_h = HBoxContainer.new()
	btn_h.add_theme_constant_override("separation", 10)
	vb.add_child(btn_h)

	if es_activo:
		var btn_gps = Button.new()
		btn_gps.text = "📍 Trazar Destino en Waze GPS"
		btn_gps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_gps.custom_minimum_size = Vector2(0, 40)
		btn_gps.add_theme_color_override("font_color", Color.WHITE)
		var st_g = StyleBoxFlat.new()
		st_g.bg_color = NEQUI_BLUE_PRIMARY
		st_g.corner_radius_top_left = 10; st_g.corner_radius_top_right = 10
		st_g.corner_radius_bottom_left = 10; st_g.corner_radius_bottom_right = 10
		btn_gps.add_theme_stylebox_override("normal", st_g)
		btn_gps.pressed.connect(func():
			var pos_obj: Vector3 = flete.get("destino_pos", flete.get("origen_pos", Vector3.ZERO))
			if gps_line and gps_line.has_method("set_destination"):
				gps_line.call("set_destination", pos_obj)
			_switch_app("waze")
		)
		btn_h.add_child(btn_gps)

		var btn_canc = Button.new()
		btn_canc.text = "✖ Cancelar"
		btn_canc.custom_minimum_size = Vector2(120, 40)
		btn_canc.pressed.connect(func():
			if gestor and gestor.has_method("cancelar_flete_activo"):
				gestor.call("cancelar_flete_activo")
			_setup_app_fletes(null)
		)
		btn_h.add_child(btn_canc)
	else:
		var btn_aceptar = Button.new()
		btn_aceptar.text = "🚛 Aceptar Flete (Lic. %s)" % cat_lic
		btn_aceptar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_aceptar.custom_minimum_size = Vector2(0, 40)
		btn_aceptar.add_theme_color_override("font_color", Color.WHITE)
		var st_a = StyleBoxFlat.new()
		st_a.bg_color = NEQUI_BLUE_PRIMARY
		st_a.corner_radius_top_left = 10; st_a.corner_radius_top_right = 10
		st_a.corner_radius_bottom_left = 10; st_a.corner_radius_bottom_right = 10
		btn_aceptar.add_theme_stylebox_override("normal", st_a)
		var fid: String = str(flete.get("id", ""))
		btn_aceptar.pressed.connect(func():
			if gestor and gestor.has_method("aceptar_flete"):
				if gestor.call("aceptar_flete", fid):
					_setup_app_fletes(null)
		)
		btn_h.add_child(btn_aceptar)

	return card

# ═════════════════════════════════════════════════════════════════════════════
#  APP: MUSICA — DESIGN SYSTEM V3 GLASSMORPHIC CYBER
# ═════════════════════════════════════════════════════════════════════════════
var playlist_vbox: VBoxContainer = null

func _setup_app_music(_parent: Control) -> void:
	if not app_container_music:
		return

	var bg_panel = app_container_music.get_node_or_null("BGPanel") as Panel
	if not bg_panel:
		bg_panel = Panel.new()
		bg_panel.name = "BGPanel"
		bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		app_container_music.add_child(bg_panel)
		app_container_music.move_child(bg_panel, 0)

	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.07, 0.12, 0.98)
	bg_style.corner_radius_top_left = 20; bg_style.corner_radius_top_right = 20
	bg_style.corner_radius_bottom_left = 20; bg_style.corner_radius_bottom_right = 20
	bg_panel.add_theme_stylebox_override("panel", bg_style)

	var root = app_container_music.get_node_or_null("RootVBox") as VBoxContainer
	if not root:
		root = VBoxContainer.new()
		root.name = "RootVBox"
		root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_theme_constant_override("separation", 0)
		app_container_music.add_child(root)

	var header = root.get_node_or_null("Header") as MarginContainer
	if not header:
		header = MarginContainer.new()
		header.name = "Header"
		header.custom_minimum_size = Vector2(0, 62)
		root.add_child(header)

	var header_hbox = header.get_node_or_null("HBox") as HBoxContainer
	if not header_hbox:
		header_hbox = HBoxContainer.new()
		header_hbox.name = "HBox"
		header.add_child(header_hbox)

	var back = header_hbox.get_node_or_null("BackButton") as Button
	if back:
		back.visible = false

	var title_lbl = header_hbox.get_node_or_null("TitleLabel") as Label
	if not title_lbl:
		title_lbl = Label.new()
		title_lbl.name = "TitleLabel"
		header_hbox.add_child(title_lbl)

	title_lbl.text = "MUSICA 🎵"
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", Color(0.75, 0.45, 1.0))

	header.add_theme_constant_override("margin_top", 16)
	header.add_theme_constant_override("margin_bottom", 6)
	header.add_theme_constant_override("margin_left", 20)
	header.add_theme_constant_override("margin_right", 20)

	var content_margin = root.get_node_or_null("ContentMargin") as MarginContainer
	if not content_margin:
		content_margin = MarginContainer.new()
		content_margin.name = "ContentMargin"
		content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root.add_child(content_margin)

	var old_content_vbox = content_margin.get_node_or_null("ContentVBox") as VBoxContainer
	if old_content_vbox:
		old_content_vbox.queue_free()

	content_margin.add_theme_constant_override("margin_left", 20)
	content_margin.add_theme_constant_override("margin_right", 20)
	content_margin.add_theme_constant_override("margin_top", 6)
	content_margin.add_theme_constant_override("margin_bottom", 16)

	# Estructura WIDESCREEN TABLET: 2 COLUMNAS (MainHBox)
	var main_hbox = content_margin.get_node_or_null("MainHBox") as HBoxContainer
	if not main_hbox:
		main_hbox = HBoxContainer.new()
		main_hbox.name = "MainHBox"
		main_hbox.add_theme_constant_override("separation", 24)
		main_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content_margin.add_child(main_hbox)

	# Columna Izquierda: Reproductor Principal (~45% ancho)
	var left_vbox = main_hbox.get_node_or_null("LeftVBox") as VBoxContainer
	if not left_vbox:
		left_vbox = VBoxContainer.new()
		left_vbox.name = "LeftVBox"
		left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_vbox.size_flags_stretch_ratio = 0.90
		left_vbox.add_theme_constant_override("separation", 12)
		main_hbox.add_child(left_vbox)

	# Columna Derecha: Playlist + Audifonos (~55% ancho)
	var right_vbox = main_hbox.get_node_or_null("RightVBox") as VBoxContainer
	if not right_vbox:
		right_vbox = VBoxContainer.new()
		right_vbox.name = "RightVBox"
		right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_vbox.size_flags_stretch_ratio = 1.10
		right_vbox.add_theme_constant_override("separation", 12)
		main_hbox.add_child(right_vbox)

	# ─── COLUMNA IZQUIERDA: TARJETA DE REPRODUCTOR PRINCIPAL ───

	# 1. Carátula / Equalizer Box (`cover`)
	var cover = left_vbox.get_node_or_null("CoverCard") as Panel
	if not cover:
		cover = Panel.new()
		cover.name = "CoverCard"
		cover.custom_minimum_size = Vector2(0, 160)
		left_vbox.add_child(cover)

	var cov_st = StyleBoxFlat.new()
	cov_st.bg_color = Color(0.09, 0.10, 0.16, 0.95)
	cov_st.corner_radius_top_left = 22; cov_st.corner_radius_top_right = 22
	cov_st.corner_radius_bottom_left = 22; cov_st.corner_radius_bottom_right = 22
	cov_st.border_width_left = 2; cov_st.border_width_top = 2
	cov_st.border_width_right = 2; cov_st.border_width_bottom = 2
	cov_st.border_color = Color(0.55, 0.25, 1.00, 0.85)
	cov_st.shadow_color = Color(0.55, 0.25, 1.00, 0.25)
	cov_st.shadow_size = 20
	cov_st.shadow_offset = Vector2(0, 6)
	cover.add_theme_stylebox_override("panel", cov_st)

	var center_viz = cover.get_node_or_null("CenterViz") as CenterContainer
	if not center_viz:
		center_viz = CenterContainer.new()
		center_viz.name = "CenterViz"
		center_viz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cover.add_child(center_viz)

	var viz_hbox = center_viz.get_node_or_null("VizHBox") as HBoxContainer
	if not viz_hbox:
		viz_hbox = HBoxContainer.new()
		viz_hbox.name = "VizHBox"
		viz_hbox.add_theme_constant_override("separation", 8)
		center_viz.add_child(viz_hbox)

	# Equalizer 16 Bars
	for child in viz_hbox.get_children():
		child.queue_free()
	visualizer_bars.clear()
	for i in range(16):
		var bar = Panel.new()
		bar.custom_minimum_size = Vector2(10, 24)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		var bar_style = StyleBoxFlat.new()
		var ratio = float(i) / 15.0
		bar_style.bg_color = Color(1.0, 0.45, 0.10).lerp(Color(0.65, 0.25, 1.00), ratio)
		bar_style.corner_radius_top_left = 4; bar_style.corner_radius_top_right = 4
		bar_style.corner_radius_bottom_left = 4; bar_style.corner_radius_bottom_right = 4
		bar.add_theme_stylebox_override("panel", bar_style)
		
		viz_hbox.add_child(bar)
		visualizer_bars.append(bar)

	# 2. Track & Artist Labels
	music_track_label = left_vbox.get_node_or_null("TrackLabel") as Label
	if not music_track_label:
		music_track_label = Label.new()
		music_track_label.name = "TrackLabel"
		left_vbox.add_child(music_track_label)

	music_track_label.add_theme_font_size_override("font_size", 30)
	music_track_label.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	music_track_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	music_track_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_track_label.clip_text = true

	music_artist_label = left_vbox.get_node_or_null("ArtistLabel") as Label
	if not music_artist_label:
		music_artist_label = Label.new()
		music_artist_label.name = "ArtistLabel"
		left_vbox.add_child(music_artist_label)

	music_artist_label.add_theme_font_size_override("font_size", 20)
	music_artist_label.add_theme_color_override("font_color", Color(0.40, 0.75, 1.00))
	music_artist_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	music_artist_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_artist_label.clip_text = true

	# 3. High tech Progress Bar & Time Labels
	music_progress_bar = left_vbox.get_node_or_null("ProgressBar") as ProgressBar
	if not music_progress_bar:
		music_progress_bar = ProgressBar.new()
		music_progress_bar.name = "ProgressBar"
		music_progress_bar.show_percentage = false
		left_vbox.add_child(music_progress_bar)

	var pb_bg = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.14, 0.16, 0.24, 0.9)
	pb_bg.corner_radius_top_left = 6; pb_bg.corner_radius_top_right = 6
	pb_bg.corner_radius_bottom_left = 6; pb_bg.corner_radius_bottom_right = 6
	var pb_fg = StyleBoxFlat.new()
	pb_fg.bg_color = Color(0.60, 0.30, 1.00, 1.0)
	pb_fg.corner_radius_top_left = 6; pb_fg.corner_radius_top_right = 6
	pb_fg.corner_radius_bottom_left = 6; pb_fg.corner_radius_bottom_right = 6
	music_progress_bar.custom_minimum_size = Vector2(0, 12)
	music_progress_bar.add_theme_stylebox_override("background", pb_bg)
	music_progress_bar.add_theme_stylebox_override("fill", pb_fg)

	var time_hbox = left_vbox.get_node_or_null("TimeHBox") as HBoxContainer
	if not time_hbox:
		time_hbox = HBoxContainer.new()
		time_hbox.name = "TimeHBox"
		left_vbox.add_child(time_hbox)

	t_start = time_hbox.get_node_or_null("StartLabel") as Label
	if not t_start:
		t_start = Label.new()
		t_start.name = "StartLabel"
		t_start.text = "0:00"
		time_hbox.add_child(t_start)

	var time_fill = Control.new()
	time_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_hbox.add_child(time_fill)

	t_end = time_hbox.get_node_or_null("EndLabel") as Label
	if not t_end:
		t_end = Label.new()
		t_end.name = "EndLabel"
		t_end.text = "0:00"
		time_hbox.add_child(t_end)

	t_start.add_theme_font_size_override("font_size", 18)
	t_start.add_theme_color_override("font_color", Color(0.70, 0.72, 0.82))
	t_end.add_theme_font_size_override("font_size", 18)
	t_end.add_theme_color_override("font_color", Color(0.70, 0.72, 0.82))

	# 4. Controls HBox (Prev, Play/Pause, Next)
	var controls_center = left_vbox.get_node_or_null("ControlsCenter") as CenterContainer
	if not controls_center:
		controls_center = CenterContainer.new()
		controls_center.name = "ControlsCenter"
		left_vbox.add_child(controls_center)

	var controls_hbox = controls_center.get_node_or_null("ControlsHBox") as HBoxContainer
	if not controls_hbox:
		controls_hbox = HBoxContainer.new()
		controls_hbox.name = "ControlsHBox"
		controls_hbox.add_theme_constant_override("separation", 24)
		controls_center.add_child(controls_hbox)

	var prev_btn = controls_hbox.get_node_or_null("PrevButton") as Button
	if not prev_btn:
		prev_btn = Button.new()
		prev_btn.name = "PrevButton"
		controls_hbox.add_child(prev_btn)

	prev_btn.flat = true
	prev_btn.custom_minimum_size = Vector2(64, 64)
	_configure_music_btn_png(prev_btn, "res://recursos/botones/play.png", func():
		var prev_idx = current_track_idx - 1
		if prev_idx < 0:
			prev_idx = music_tracks.size() - 1
		_load_track(prev_idx)
	, true)

	play_btn = controls_hbox.get_node_or_null("PlayPauseButton") as Button
	if not play_btn:
		play_btn = Button.new()
		play_btn.name = "PlayPauseButton"
		controls_hbox.add_child(play_btn)

	play_btn.flat = true
	play_btn.custom_minimum_size = Vector2(80, 80)
	play_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	play_btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	play_btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	play_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	for conn in play_btn.pressed.get_connections():
		play_btn.pressed.disconnect(conn["callable"])
	play_btn.pressed.connect(_toggle_music_playback)

	play_btn_texture = play_btn.get_node_or_null("PlayTexture") as TextureRect
	if not play_btn_texture:
		play_btn_texture = TextureRect.new()
		play_btn_texture.name = "PlayTexture"
		play_btn.add_child(play_btn_texture)
	play_btn_texture.texture = load("res://recursos/botones/play.png") as Texture2D

	var mat_play = ShaderMaterial.new()
	mat_play.shader = load("res://shaders/ui/IconoBlanco.gdshader") as Shader
	mat_play.set_shader_parameter("icon_color", Color(1.0, 1.0, 1.0, 1.0))
	play_btn_texture.material = mat_play
	play_btn_texture.modulate = Color.WHITE
	play_btn_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play_btn_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	play_btn_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_btn_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	play_btn.pivot_offset = Vector2(40, 40)
	for conn in play_btn.mouse_entered.get_connections():
		play_btn.mouse_entered.disconnect(conn["callable"])
	play_btn.mouse_entered.connect(func():
		var tw = play_btn.create_tween().set_parallel(true)
		tw.tween_property(play_btn, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	for conn in play_btn.mouse_exited.get_connections():
		play_btn.mouse_exited.disconnect(conn["callable"])
	play_btn.mouse_exited.connect(func():
		var tw = play_btn.create_tween().set_parallel(true)
		tw.tween_property(play_btn, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)

	var next_btn = controls_hbox.get_node_or_null("NextButton") as Button
	if not next_btn:
		next_btn = Button.new()
		next_btn.name = "NextButton"
		controls_hbox.add_child(next_btn)

	next_btn.flat = true
	next_btn.custom_minimum_size = Vector2(64, 64)
	_configure_music_btn_png(next_btn, "res://recursos/botones/play.png", func():
		var next_idx = (current_track_idx + 1) % music_tracks.size()
		_load_track(next_idx)
	, false)

	# 5. Boton Agregar Musica Local
	var add_music_btn = left_vbox.get_node_or_null("AddMusicBtn") as Button
	if not add_music_btn:
		add_music_btn = Button.new()
		add_music_btn.name = "AddMusicBtn"
		add_music_btn.text = "➕ AGREGAR MÚSICA LOCAL (.MP3, .OGG, .WAV)"
		add_music_btn.custom_minimum_size = Vector2(0, 48)
		add_music_btn.add_theme_font_size_override("font_size", 18)
		add_music_btn.add_theme_color_override("font_color", Color.WHITE)
		
		var add_st = StyleBoxFlat.new()
		add_st.bg_color = Color(0.12, 0.16, 0.28, 0.90)
		add_st.border_width_left = 2; add_st.border_width_top = 2
		add_st.border_width_right = 2; add_st.border_width_bottom = 2
		add_st.border_color = Color(0.40, 0.75, 1.00, 0.85)
		add_st.corner_radius_top_left = 12; add_st.corner_radius_top_right = 12
		add_st.corner_radius_bottom_left = 12; add_st.corner_radius_bottom_right = 12
		add_music_btn.add_theme_stylebox_override("normal", add_st)
		
		var add_st_h = add_st.duplicate() as StyleBoxFlat
		add_st_h.bg_color = Color(0.18, 0.24, 0.40, 0.95)
		add_st_h.border_color = Color(0.50, 0.85, 1.00)
		add_music_btn.add_theme_stylebox_override("hover", add_st_h)
		add_music_btn.pressed.connect(_abrir_dialogo_agregar_musica_local)
		left_vbox.add_child(add_music_btn)

	# ─── COLUMNA DERECHA: PLAYLIST DE CANCIONES Y AUDIFONOS ───

	# 1. Contenedor Playlist
	var playlist_panel = right_vbox.get_node_or_null("PlaylistPanel") as PanelContainer
	if not playlist_panel:
		playlist_panel = PanelContainer.new()
		playlist_panel.name = "PlaylistPanel"
		playlist_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		
		var pl_st = StyleBoxFlat.new()
		pl_st.bg_color = Color(0.07, 0.08, 0.14, 0.75)
		pl_st.corner_radius_top_left = 18; pl_st.corner_radius_top_right = 18
		pl_st.corner_radius_bottom_left = 18; pl_st.corner_radius_bottom_right = 18
		pl_st.border_width_left = 1; pl_st.border_width_top = 1
		pl_st.border_width_right = 1; pl_st.border_width_bottom = 1
		pl_st.border_color = Color(0.30, 0.20, 0.45, 0.50)
		playlist_panel.add_theme_stylebox_override("panel", pl_st)
		
		var pl_margin = MarginContainer.new()
		pl_margin.add_theme_constant_override("margin_left", 14); pl_margin.add_theme_constant_override("margin_right", 14)
		pl_margin.add_theme_constant_override("margin_top", 12); pl_margin.add_theme_constant_override("margin_bottom", 12)
		playlist_panel.add_child(pl_margin)
		
		var pl_vbox = VBoxContainer.new()
		pl_vbox.add_theme_constant_override("separation", 10)
		pl_margin.add_child(pl_vbox)
		
		var pl_title = Label.new()
		pl_title.text = "📋 LISTA DE CANCIONES"
		pl_title.add_theme_font_size_override("font_size", 20)
		pl_title.add_theme_color_override("font_color", Color(0.75, 0.45, 1.00))
		pl_vbox.add_child(pl_title)
		
		var pl_scroll = ScrollContainer.new()
		pl_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		pl_vbox.add_child(pl_scroll)
		
		playlist_vbox = VBoxContainer.new()
		playlist_vbox.name = "PlaylistVBox"
		playlist_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		playlist_vbox.add_theme_constant_override("separation", 8)
		pl_scroll.add_child(playlist_vbox)
		
		right_vbox.add_child(playlist_panel)
	else:
		playlist_vbox = playlist_panel.find_child("PlaylistVBox", true, false) as VBoxContainer

	# 2. Headphones Card Dark Glass Styling
	var hp_card = right_vbox.get_node_or_null("HeadphonesCard") as PanelContainer
	if not hp_card:
		hp_card = PanelContainer.new()
		hp_card.name = "HeadphonesCard"
		
		var hp_st = StyleBoxFlat.new()
		hp_st.bg_color = Color(0.08, 0.10, 0.16, 0.90)
		hp_st.corner_radius_top_left = 18; hp_st.corner_radius_top_right = 18
		hp_st.corner_radius_bottom_left = 18; hp_st.corner_radius_bottom_right = 18
		hp_st.border_width_left = 1; hp_st.border_width_top = 1
		hp_st.border_width_right = 1; hp_st.border_width_bottom = 1
		hp_st.border_color = Color(0.20, 0.60, 1.00, 0.5)
		hp_card.add_theme_stylebox_override("panel", hp_st)
		
		var hp_m = MarginContainer.new()
		hp_m.add_theme_constant_override("margin_left", 14); hp_m.add_theme_constant_override("margin_right", 14)
		hp_m.add_theme_constant_override("margin_top", 10); hp_m.add_theme_constant_override("margin_bottom", 10)
		hp_card.add_child(hp_m)
		
		var hp_vbox = VBoxContainer.new()
		hp_vbox.add_theme_constant_override("separation", 8)
		hp_m.add_child(hp_vbox)
		
		music_headphones_warning = Label.new()
		music_headphones_warning.name = "WarningLabel"
		music_headphones_warning.add_theme_font_size_override("font_size", 16)
		hp_vbox.add_child(music_headphones_warning)
		
		music_headphones_btn = Button.new()
		music_headphones_btn.name = "TestBtn"
		music_headphones_btn.custom_minimum_size = Vector2(0, 44)
		music_headphones_btn.add_theme_font_size_override("font_size", 16)
		
		var test_btn_st = StyleBoxFlat.new()
		test_btn_st.bg_color = C_ACCENT2
		test_btn_st.corner_radius_top_left = 12; test_btn_st.corner_radius_top_right = 12
		test_btn_st.corner_radius_bottom_left = 12; test_btn_st.corner_radius_bottom_right = 12
		var test_btn_st_h = test_btn_st.duplicate() as StyleBoxFlat
		test_btn_st_h.bg_color = C_ACCENT2 * 1.15
		music_headphones_btn.add_theme_stylebox_override("normal", test_btn_st)
		music_headphones_btn.add_theme_stylebox_override("hover", test_btn_st_h)
		music_headphones_btn.add_theme_stylebox_override("pressed", test_btn_st)
		music_headphones_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		music_headphones_btn.add_theme_color_override("font_color", Color.WHITE)
		
		music_headphones_btn.pressed.connect(func():
			tiene_audifonos = !tiene_audifonos
			if DatosUsuario:
				if "tiene_audifonos" in DatosUsuario:
					DatosUsuario.tiene_audifonos = tiene_audifonos
				else:
					DatosUsuario.set("tiene_audifonos", tiene_audifonos)
			_update_music_display()
		)
		hp_vbox.add_child(music_headphones_btn)
		
		right_vbox.add_child(hp_card)

	_update_music_display()
	
	if _font:
		_apply_font_recursive(app_container_music)

func _configure_music_btn_png(btn: Button, png_path: String, action: Callable, is_flipped: bool = false) -> void:
	if not btn:
		return
	btn.flat = true
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	for child in btn.get_children():
		child.queue_free()
	
	for conn in btn.pressed.get_connections():
		btn.pressed.disconnect(conn["callable"])
	btn.pressed.connect(action)

	var rect = TextureRect.new()
	rect.texture = load(png_path) as Texture2D
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.flip_h = is_flipped
	
	var mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/ui/IconoBlanco.gdshader") as Shader
	mat.set_shader_parameter("icon_color", Color(1.0, 1.0, 1.0, 1.0))
	rect.material = mat
	rect.modulate = Color.WHITE

	btn.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.offset_left = 4; rect.offset_right = -4
	rect.offset_top = 4; rect.offset_bottom = -4

	btn.pivot_offset = btn.custom_minimum_size / 2
	for conn in btn.mouse_entered.get_connections():
		btn.mouse_entered.disconnect(conn["callable"])
	btn.mouse_entered.connect(func():
		var tw = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	for conn in btn.mouse_exited.get_connections():
		btn.mouse_exited.disconnect(conn["callable"])
	btn.mouse_exited.connect(func():
		var tw = btn.create_tween().set_parallel(true)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)

func _toggle_music_playback() -> void:
	if not music_player:
		return
	is_playing_music = !is_playing_music
	if is_playing_music:
		if not music_player.playing:
			if not music_player.stream:
				_load_track(current_track_idx)
			else:
				music_player.play()
		else:
			music_player.stream_paused = false
		if play_btn_texture:
			play_btn_texture.texture = load("res://recursos/iconos app/pausa.png") as Texture2D
	else:
		if music_player.playing:
			music_player.stream_paused = true
		if play_btn_texture:
			play_btn_texture.texture = load("res://recursos/botones/play.png") as Texture2D

func _abrir_dialogo_agregar_musica_local() -> void:
	var file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	file_dialog.filters = PackedStringArray([
		"*.mp3 ; Archivos MP3 (*.mp3)",
		"*.ogg ; Archivos OGG (*.ogg)",
		"*.wav ; Archivos WAV (*.wav)"
	])
	file_dialog.title = "Seleccionar Canciones Locales (MP3, OGG, WAV)"
	file_dialog.use_native_dialog = true
	file_dialog.size = Vector2i(900, 650)
	file_dialog.files_selected.connect(_on_archivos_musica_seleccionados)
	add_child(file_dialog)
	file_dialog.popup_centered()

func _limpiar_uri_ruta(path: String) -> String:
	var p = path.uri_decode()
	if "primary:" in p:
		p = p.rsplit("primary:", false, 1)[-1]
	elif "primary/" in p:
		p = p.rsplit("primary/", false, 1)[-1]
	elif "raw:" in p:
		p = p.rsplit("raw:", false, 1)[-1]
		
	p = p.replace("\\", "/")
	if "?" in p:
		p = p.split("?")[0]
		
	var fname = p.get_file()
	if fname.is_empty():
		var parts = p.rsplit("/", false, 1)
		if parts.size() > 0:
			fname = parts[-1]
	return fname

func _parsear_nombre_cancion(path: String) -> Dictionary:
	var raw_file_name = _limpiar_uri_ruta(path)
	var raw_name = raw_file_name.get_basename().strip_edges()
	var clean_name = raw_name
	
	# 1. Limpiar numero de pista al inicio (ej: "01 - ", "1. ", "02_")
	var regex_track = RegEx.new()
	if regex_track.compile("^\\d{1,3}[\\.\\-_\\s]+") == OK:
		clean_name = regex_track.sub(clean_name, "").strip_edges()
		
	# 2. Limpiar etiquetas comunes de descargas (ej: (Official Video), [Audio HD], etc.)
	var regex_clean = RegEx.new()
	if regex_clean.compile("(?i)\\([^)]*(video|audio|lyric|letra|oficial|official|hd|4k|remix|ft|feat)[^)]*\\)|\\[[^\\]]*(video|audio|lyric|letra|oficial|official|hd|4k|remix|ft|feat)[^\\]]*\\]") == OK:
		clean_name = regex_clean.sub(clean_name, "", true).strip_edges()
		
	if clean_name.is_empty():
		clean_name = raw_name
		
	var title = clean_name
	var artist = "Musica Local"
	
	# 3. Detectar separador entre Autor y Cancion (ej: "Artista - Cancion")
	var sep = ""
	if " - " in clean_name:
		sep = " - "
	elif " – " in clean_name:
		sep = " – "
	elif " — " in clean_name:
		sep = " — "
	elif " _ " in clean_name:
		sep = " _ "
	elif "-" in clean_name and not clean_name.begins_with("-"):
		sep = "-"
		
	if sep != "":
		var parts = clean_name.split(sep, false, 2)
		if parts.size() >= 2:
			var p1 = parts[0].strip_edges()
			var p2 = parts[1].strip_edges()
			if not p1.is_empty() and not p2.is_empty():
				artist = p1
				title = p2
				
	return {
		"title": title,
		"artist": artist
	}

const PLAYLIST_SAVE_PATH: String = "user://playlist.cfg"

func _cargar_playlist_guardada() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(PLAYLIST_SAVE_PATH) == OK:
		var saved_tracks = cfg.get_value("playlist", "tracks", [])
		if saved_tracks is Array and not saved_tracks.is_empty():
			var default_files = ["res://recursos/Musica/Aire-de-son.mp3", "res://recursos/Musica/Puya-vallenata.mp3"]
			var temp_tracks: Array = [
				{"title":"Aire de Son", "artist":"Nuestra Tierra", "file":"res://recursos/Musica/Aire-de-son.mp3"},
				{"title":"Puya Vallenata", "artist":"Nuestra Tierra", "file":"res://recursos/Musica/Puya-vallenata.mp3"},
			]
			for item in saved_tracks:
				if item is Dictionary and item.has("file"):
					var file_path = str(item["file"])
					if file_path in default_files:
						continue
					if file_path.begins_with("res://") or FileAccess.file_exists(file_path):
						temp_tracks.append({
							"title": str(item.get("title", "Cancion Local")),
							"artist": str(item.get("artist", "Musica Local")),
							"file": file_path
						})
			music_tracks = temp_tracks

func _guardar_playlist_local() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("playlist", "tracks", music_tracks)
	cfg.save(PLAYLIST_SAVE_PATH)

func _on_archivos_musica_seleccionados(paths: PackedStringArray) -> void:
	var agregadas: int = 0
	for path in paths:
		var parsed = _parsear_nombre_cancion(path)
		var title = parsed["title"]
		var artist = parsed["artist"]
		
		var ya_existe = false
		for trk in music_tracks:
			if trk.has("file") and trk["file"] == path:
				ya_existe = true
				break
		if not ya_existe:
			music_tracks.append({
				"title": title,
				"artist": artist,
				"file": path
			})
			agregadas += 1
			
	if agregadas > 0:
		_guardar_playlist_local()
		_update_music_display()
		var new_idx = music_tracks.size() - agregadas
		is_playing_music = true
		_load_track(new_idx)
		notificar("¡" + str(agregadas) + " cancion(es) agregada(s) a la playlist!", "exito")
	else:
		notificar("Las canciones seleccionadas ya estan en la playlist", "alerta")

func _cargar_audio_local(path: String) -> AudioStream:
	var ext = path.get_extension().to_lower()
	if ext == "mp3":
		var mp3 = AudioStreamMP3.new()
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			mp3.data = file.get_buffer(file.get_length())
			file.close()
			return mp3
	elif ext == "ogg":
		return AudioStreamOggVorbis.load_from_file(path)
	elif ext == "wav":
		var wav = AudioStreamWAV.new()
		var file = FileAccess.open(path, FileAccess.READ)
		if file:
			wav.data = file.get_buffer(file.get_length())
			file.close()
			return wav
	return null

func _load_track(idx: int) -> void:
	if not music_player or music_tracks.is_empty():
		return
	current_track_idx = clamp(idx, 0, music_tracks.size() - 1)
	var track = music_tracks[current_track_idx]
	if track.has("file"):
		var path = track["file"]
		var stream: AudioStream = null
		if path.begins_with("res://"):
			stream = load(path) as AudioStream
		else:
			stream = _cargar_audio_local(path)
			
		if stream:
			music_player.stream = stream
			if is_playing_music:
				music_player.play()
				music_player.stream_paused = false
				if play_btn_texture:
					play_btn_texture.texture = load("res://recursos/iconos app/pausa.png") as Texture2D
			else:
				music_player.stop()
				if play_btn_texture:
					play_btn_texture.texture = load("res://recursos/botones/play.png") as Texture2D
		else:
			notificar("No se pudo cargar el archivo local: " + path.get_file(), "alerta")
	_update_music_display()

func _update_music_display() -> void:
	if music_track_label:
		music_track_label.text  = music_tracks[current_track_idx]["title"]
	if music_artist_label:
		music_artist_label.text = "🎵 " + music_tracks[current_track_idx]["artist"]
	if music_player and music_player.stream:
		var length = music_player.stream.get_length()
		if music_progress_bar:
			music_progress_bar.max_value = length
		if t_end:
			t_end.text = _format_time(length)
	else:
		if music_progress_bar:
			music_progress_bar.max_value = 100
		if t_end:
			t_end.text = "0:00"
			
	if is_instance_valid(playlist_vbox):
		for child in playlist_vbox.get_children():
			child.queue_free()
		for idx in range(music_tracks.size()):
			var trk = music_tracks[idx]
			var is_current = (idx == current_track_idx)
			
			var row_hbox = HBoxContainer.new()
			row_hbox.add_theme_constant_override("separation", 6)
			
			var trk_btn = Button.new()
			trk_btn.text = (" ▶  " if is_current else " 🎵 ") + str(idx + 1) + ". " + trk["title"] + "  —  " + trk["artist"]
			trk_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			trk_btn.custom_minimum_size = Vector2(0, 56)
			trk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			trk_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			trk_btn.clip_text = true
			
			var st = StyleBoxFlat.new()
			st.bg_color = Color(0.18, 0.12, 0.32, 0.95) if is_current else Color(0.09, 0.10, 0.16, 0.80)
			st.border_width_left = 3 if is_current else 1
			st.border_color = Color(0.65, 0.35, 1.00) if is_current else Color(0.20, 0.25, 0.35, 0.5)
			st.corner_radius_top_left = 12; st.corner_radius_top_right = 12
			st.corner_radius_bottom_left = 12; st.corner_radius_bottom_right = 12
			st.content_margin_left = 14; st.content_margin_right = 14
			trk_btn.add_theme_stylebox_override("normal", st)
			
			var st_h = st.duplicate() as StyleBoxFlat
			st_h.bg_color = Color(0.25, 0.18, 0.42, 0.95)
			st_h.border_color = Color(0.75, 0.45, 1.00)
			trk_btn.add_theme_stylebox_override("hover", st_h)
			
			trk_btn.add_theme_font_size_override("font_size", 24)
			trk_btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0) if is_current else Color(0.70, 0.72, 0.82))
			if _font:
				trk_btn.add_theme_font_override("font", _font)
				
			var target_idx = idx
			trk_btn.pressed.connect(func():
				is_playing_music = true
				_load_track(target_idx)
			)
			row_hbox.add_child(trk_btn)

			var file_path = str(trk.get("file", ""))
			if not file_path.begins_with("res://recursos/Musica/"):
				var del_btn = Button.new()
				del_btn.text = "🗑"
				del_btn.custom_minimum_size = Vector2(52, 56)
				del_btn.add_theme_font_size_override("font_size", 20)
				
				var del_st = StyleBoxFlat.new()
				del_st.bg_color = Color(0.35, 0.08, 0.12, 0.85)
				del_st.border_width_left = 1; del_st.border_width_top = 1
				del_st.border_width_right = 1; del_st.border_width_bottom = 1
				del_st.border_color = Color(0.85, 0.20, 0.30, 0.8)
				del_st.corner_radius_top_left = 12; del_st.corner_radius_top_right = 12
				del_st.corner_radius_bottom_left = 12; del_st.corner_radius_bottom_right = 12
				del_btn.add_theme_stylebox_override("normal", del_st)
				
				var del_st_h = del_st.duplicate() as StyleBoxFlat
				del_st_h.bg_color = Color(0.55, 0.12, 0.18, 0.95)
				del_btn.add_theme_stylebox_override("hover", del_st_h)
				del_btn.add_theme_stylebox_override("pressed", del_st)
				del_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
				
				var del_target = idx
				del_btn.pressed.connect(func():
					if del_target < music_tracks.size():
						music_tracks.remove_at(del_target)
						_guardar_playlist_local()
						if current_track_idx >= music_tracks.size():
							current_track_idx = max(0, music_tracks.size() - 1)
						_update_music_display()
						notificar("Cancion eliminada de la playlist", "alerta")
				)
				row_hbox.add_child(del_btn)
				
			playlist_vbox.add_child(row_hbox)

	if music_headphones_warning:
		music_headphones_warning.add_theme_font_size_override("font_size", 16)
		if _player_has_headphones():
			music_headphones_warning.text = "🎧 AUDIFONOS CONECTADOS\nAudio de alta fidelidad HD"
			music_headphones_warning.add_theme_color_override("font_color", Color(0.20, 0.85, 0.45))
		else:
			music_headphones_warning.text = "⚠ MODO ALTAVOZ VEHICULO\nConecta audifonos para escuchar en segundo plano"
			music_headphones_warning.add_theme_color_override("font_color", Color(1.00, 0.60, 0.10))

	if music_headphones_btn:
		music_headphones_btn.add_theme_font_size_override("font_size", 16)
		if _player_has_headphones():
			music_headphones_btn.text = "Desconectar Audifonos"
		else:
			music_headphones_btn.text = "Conectar Audifonos"

func _player_has_headphones() -> bool:
	if DatosUsuario and "tiene_audifonos" in DatosUsuario:
		return DatosUsuario.tiene_audifonos
	if player and "tiene_audifonos" in player:
		return player.tiene_audifonos
	return tiene_audifonos

func _format_time(secs: float) -> String:
	var m = int(secs / 60.0)
	var s = int(secs) % 60
	return "%d:%02d" % [m, s]

# ═════════════════════════════════════════════════════════════════════════════
#  APP: GARAGE -> AUXILIO MECANICO 24/7 (Estilo iPad Pro minimalista)
# ═════════════════════════════════════════════════════════════════════════════
func _setup_app_garage(_parent: Control) -> void:
	if not app_container_garage:
		return
	for child in app_container_garage.get_children():
		child.queue_free()

	# Fondo carbón uniforme y descansado (sin resplandores saturados)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.068, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	app_container_garage.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 92)
	app_container_garage.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 26)
	margin.add_child(root)

	var desc_font: FontFile = load("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf") as FontFile

	# Cabecera sobria estilo iPadOS
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 20)
	root.add_child(hdr)

	var ico := TextureRect.new()
	ico.texture = load("res://recursos/iconos app/app_garaje.svg") as Texture2D
	ico.custom_minimum_size = Vector2(80, 80)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr.add_child(ico)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 2)
	hdr.add_child(title_box)

	var title_lbl := Label.new()
	title_lbl.text = "Auxilio Mecanico"
	title_lbl.add_theme_font_size_override("font_size", 40)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98, 0.98))
	if _font: title_lbl.add_theme_font_override("font", _font)
	title_box.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Asistencia en carretera 24/7"
	sub_lbl.add_theme_font_size_override("font_size", 22)
	sub_lbl.add_theme_color_override("font_color", Color(0.64, 0.69, 0.76, 0.92))
	if desc_font: sub_lbl.add_theme_font_override("font", desc_font)
	title_box.add_child(sub_lbl)

	# Cuadrícula 2x2 limpia (misma paleta monocromática + acento ámbar único)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	root.add_child(grid)

	var opciones := [
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.COMBUSTIBLE,
			"icono": "res://recursos/iconos app/auxilio/ico_combustible.svg",
			"titulo": "Combustible 140 L",
			"desc": "Diesel o gasolina directo al tanque en carretera.",
			"tarifa": 60000
		},
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.PINCHAZO,
			"icono": "res://recursos/iconos app/auxilio/ico_llanta.svg",
			"titulo": "Cambio de Llanta",
			"desc": "Montaje con gato hidraulico y calibracion a 110 PSI.",
			"tarifa": 85000
		},
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.AVERIA_MECANICA,
			"icono": "res://recursos/iconos app/auxilio/ico_motor.svg",
			"titulo": "Averia Mecanica",
			"desc": "Diagnostico de inyeccion, motor y temperatura.",
			"tarifa": 120000
		},
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.DESVOLCAR_RESCATE,
			"icono": "res://recursos/iconos app/auxilio/ico_grua.svg",
			"titulo": "Grua y Winche",
			"desc": "Rescate pesado y desvolcado si saliste de la via.",
			"tarifa": 150000
		}
	]

	for opc in opciones:
		var tipo_svc = opc["tipo"]
		grid.add_child(_make_garage_item(
			str(opc["icono"]),
			str(opc["titulo"]),
			str(opc["desc"]),
			int(opc["tarifa"]),
			func():
				close_phone()
				ServicioMecanicoCarretera.solicitar_servicio(tipo_svc)
		))

func _make_garage_item(icon_path: String, name_: String, desc: String, tarifa: int = 0, action: Callable = Callable()) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.095, 0.105, 0.125, 0.90)
	st.set_border_width_all(1)
	st.border_color = Color(0.84, 0.88, 0.94, 0.14)
	st.set_corner_radius_all(26)
	st.shadow_color = Color(0, 0, 0, 0.34)
	st.shadow_size = 14
	st.shadow_offset = Vector2(0, 4)
	st.set_content_margin_all(26)
	card.add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vbox)

	var desc_font: FontFile = load("res://recursos/fonts/creato_display/CreatoDisplay-Medium.otf") as FontFile

	# Fila superior: Icono SVG grande + Título y Precio
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 22)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var ico_rect := TextureRect.new()
	ico_rect.texture = load(icon_path) as Texture2D
	ico_rect.custom_minimum_size = Vector2(116, 116)
	ico_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(ico_rect)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vbox.add_theme_constant_override("separation", 4)
	title_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(title_vbox)

	var title_lbl := Label.new()
	title_lbl.text = name_
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", Color(0.96, 0.97, 0.99, 0.98))
	if _font: title_lbl.add_theme_font_override("font", _font)
	title_vbox.add_child(title_lbl)

	var price_lbl := Label.new()
	price_lbl.text = _formatear_pesos_colombianos(tarifa)
	price_lbl.add_theme_font_size_override("font_size", 22)
	price_lbl.add_theme_color_override("font_color", C_AMBER)
	if _font: price_lbl.add_theme_font_override("font", _font)
	title_vbox.add_child(price_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 24)
	desc_lbl.add_theme_color_override("font_color", Color(0.74, 0.78, 0.84, 0.94))
	if desc_font: desc_lbl.add_theme_font_override("font", desc_font)
	vbox.add_child(desc_lbl)

	# Botón pill discreto estilo iPadOS
	var cta := PanelContainer.new()
	cta.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	cta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cta_st := StyleBoxFlat.new()
	cta_st.bg_color = Color(0.88, 0.68, 0.28, 0.16)
	cta_st.set_border_width_all(1)
	cta_st.border_color = Color(0.88, 0.68, 0.28, 0.50)
	cta_st.set_corner_radius_all(20)
	cta_st.content_margin_left = 26; cta_st.content_margin_right = 26
	cta_st.content_margin_top = 10; cta_st.content_margin_bottom = 10
	cta.add_theme_stylebox_override("panel", cta_st)
	vbox.add_child(cta)

	var cta_lbl := Label.new()
	cta_lbl.text = "Solicitar  ›"
	cta_lbl.add_theme_font_size_override("font_size", 20)
	cta_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.72))
	if _font: cta_lbl.add_theme_font_override("font", _font)
	cta.add_child(cta_lbl)

	if action.is_valid():
		var click_btn := Button.new()
		click_btn.flat = true
		click_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		click_btn.focus_mode = Control.FOCUS_NONE
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		click_btn.pressed.connect(action)
		card.add_child(click_btn)
		click_btn.mouse_entered.connect(func():
			var sh := st.duplicate() as StyleBoxFlat
			sh.bg_color = Color(0.135, 0.148, 0.175, 0.96)
			sh.border_color = Color(0.88, 0.68, 0.28, 0.55)
			card.add_theme_stylebox_override("panel", sh)
		)
		click_btn.mouse_exited.connect(func():
			card.add_theme_stylebox_override("panel", st)
		)

	return card

# ═════════════════════════════════════════════════════════════════════════════
#  APP: AJUSTES
# ═════════════════════════════════════════════════════════════════════════════
func _on_tablet_back_pressed() -> void:
	if current_app == "settings":
		if _settings_categoria_actual in ["controles_camara_camion", "controles_camara_pj"]:
			_setup_app_settings(null, "controles_camara")
			return
		elif _settings_categoria_actual in ["controles_camara", "controles_manejo"]:
			_setup_app_settings(null, "controles")
			return
		elif _settings_categoria_actual != "":
			_setup_app_settings(null, "")
			return
	if current_app == "soporte" and is_instance_valid(app_container_support) and app_container_support.has_method("manejar_regresar"):
		if app_container_support.call("manejar_regresar"):
			return
	_switch_app("home")

func _setup_app_settings(_parent: Control, categoria_activa: String = "") -> void:
	if not app_container_settings:
		return
	_settings_categoria_actual = categoria_activa
	for child in app_container_settings.get_children():
		app_container_settings.remove_child(child)
		child.queue_free()

	var root = VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	app_container_settings.add_child(root)

	var titulos_cat := {
		"graficos": "GRAFICOS Y RENDIMIENTO",
		"audio": "AUDIO Y SONIDO",
		"controles": "CAMARA Y CONTROLES",
		"controles_camara": "CAMARA",
		"controles_camara_camion": "CAMARA - VEHICULO",
		"controles_camara_pj": "CAMARA - PERSONAJE",
		"controles_manejo": "CONTROLES",
		"partida": "PARTIDA Y SALIDA"
	}
	var titulo_hdr: String = titulos_cat.get(categoria_activa, "AJUSTES DEL SISTEMA")
	var hdr = _make_app_header(titulo_hdr, Color(0.88, 0.68, 0.28), "", func(): pass)
	for ch in hdr.get_children():
		if ch is HBoxContainer:
			for b in ch.get_children():
				if b is Button:
					b.visible = false
	root.add_child(hdr)

	var scroll = ScrollContainer.new()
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

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 18)
	scroll.add_child(vbox)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left",  70)
	margin.add_theme_constant_override("margin_right", 70)
	margin.add_theme_constant_override("margin_top",   28)
	margin.add_theme_constant_override("margin_bottom",28)
	vbox.add_child(margin)

	var inner = VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 18)
	margin.add_child(inner)

	# ── MENÚ PRINCIPAL DE CATEGORÍAS (únicamente categorías, uniformes y ocupando la tableta) ──
	if categoria_activa == "":
		vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cats := [
			{"id": "graficos",  "titulo": "GRAFICOS Y RENDIMIENTO"},
			{"id": "audio",     "titulo": "AUDIO Y SONIDO"},
			{"id": "controles", "titulo": "CAMARA Y CONTROLES"},
			{"id": "partida",   "titulo": "PARTIDA Y SALIDA"}
		]
		for c in cats:
			inner.add_child(_make_settings_category_card(c["titulo"], func():
				_setup_app_settings(_parent, c["id"])
			))
		var cfg_q := ConfigFile.new()
		cfg_q.load("user://settings.cfg")
		var traf_on := bool(cfg_q.get_value("juego", "trafico_activo", true))
		inner.add_child(_make_settings_toggle("TRAFICO IA", traf_on, func(on: bool):
			var sm := get_node_or_null("/root/SettingsManager")
			if sm and sm.has_method("set_trafico_activo"):
				sm.call("set_trafico_activo", on, true)
			else:
				var c := ConfigFile.new()
				c.load("user://settings.cfg")
				c.set_value("juego", "trafico_activo", on)
				c.save("user://settings.cfg")
			notificar("Tráfico " + ("activado" if on else "desactivado"), "exito")
		))
		return

	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")

	var aplicar_setting := func(sec: String, key: String, val) -> void:
		var c := ConfigFile.new()
		c.load("user://settings.cfg")
		c.set_value(sec, key, val)
		c.save("user://settings.cfg")
		var sm := get_node_or_null("/root/SettingsManager")
		if sm and sm.has_method("apply_all_settings"):
			sm.apply_all_settings()

	match categoria_activa:
		"graficos":
			var preset_actual := int(cfg.get_value("graficos", "calidad", 1))
			inner.add_child(_make_settings_chip_card("CALIDAD GRAFICA", ["BAJO", "MEDIO", "ALTO", "ULTRA"], preset_actual, func(idx: int):
				var sm := get_node_or_null("/root/SettingsManager")
				if sm and sm.has_method("apply_preset"):
					sm.apply_preset(idx)
				notificar("Calidad grafica actualizada", "exito")
				call_deferred("_setup_app_settings", _parent, "graficos")
			))

			var r_scale := float(cfg.get_value("graficos", "render_scale", 75))
			inner.add_child(_make_settings_slider("ESCALA DE RESOLUCION", 50.0, 100.0, 5.0, r_scale, "%", func(v: float):
				aplicar_setting.call("graficos", "render_scale", int(v))
			))

			inner.add_child(_make_settings_chip_card("LIMITE DE FPS", ["30", "60", "90", "120", "MAX"], int(cfg.get_value("graficos", "fps", 1)), func(idx: int):
				aplicar_setting.call("graficos", "fps", idx)
			))

			inner.add_child(_make_settings_chip_card("SOMBRAS", ["OFF", "BAJA", "MEDIA", "ALTA"], int(cfg.get_value("graficos", "sombras", 1)), func(idx: int):
				aplicar_setting.call("graficos", "sombras", idx)
			))

			inner.add_child(_make_settings_toggle("V-SYNC", bool(cfg.get_value("graficos", "vsync", true)), func(on: bool):
				aplicar_setting.call("graficos", "vsync", on)
			))
			inner.add_child(_make_settings_toggle("BRILLO / GLOW", bool(cfg.get_value("graficos", "glow_enabled", true)), func(on: bool):
				aplicar_setting.call("graficos", "glow_enabled", on)
			))
			inner.add_child(_make_settings_toggle("OCLUSION AMBIENTAL (SSAO)", bool(cfg.get_value("graficos", "ssao_enabled", false)), func(on: bool):
				aplicar_setting.call("graficos", "ssao_enabled", on)
			))
			inner.add_child(_make_settings_toggle("DESENFOQUE LEJANO (DOF)", bool(cfg.get_value("graficos", "dof_far_enabled", false)), func(on: bool):
				aplicar_setting.call("graficos", "dof_far_enabled", on)
			))
			inner.add_child(_make_settings_chip_card("FOLLAJE / VEGETACION", ["OFF", "BAJO", "MEDIO", "ALTO"], int(cfg.get_value("graficos", "follaje_calidad", 2)), func(idx: int):
				aplicar_setting.call("graficos", "follaje_calidad", idx)
			))
			inner.add_child(_make_settings_toggle("LUCES DE MAPA (FAROLAS)", bool(cfg.get_value("graficos", "luces_mapa", true)), func(on: bool):
				aplicar_setting.call("graficos", "luces_mapa", on)
			))
			inner.add_child(_make_settings_toggle("OCLUSION CULLING 3D", bool(cfg.get_value("graficos", "occlusion_culling", true)), func(on: bool):
				aplicar_setting.call("graficos", "occlusion_culling", on)
			))
			inner.add_child(_make_settings_toggle("MODO BAJO CONSUMO RAM (4 GB)", bool(cfg.get_value("graficos", "modo_bajo_ram", false)), func(on: bool):
				aplicar_setting.call("graficos", "modo_bajo_ram", on)
			))

		"audio":
			inner.add_child(_make_settings_slider("VOLUMEN GENERAL", 0.0, 100.0, 5.0, float(cfg.get_value("audio", "vol_general", 100)), "%", func(v: float):
				aplicar_setting.call("audio", "vol_general", int(v))
			))
			inner.add_child(_make_settings_slider("MUSICA", 0.0, 100.0, 5.0, float(cfg.get_value("audio", "musica", 80)), "%", func(v: float):
				aplicar_setting.call("audio", "musica", int(v))
			))
			inner.add_child(_make_settings_slider("EFECTOS Y MOTOR", 0.0, 100.0, 5.0, float(cfg.get_value("audio", "efectos", 100)), "%", func(v: float):
				aplicar_setting.call("audio", "efectos", int(v))
			))

		"controles":
			vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var subcats := [
				{"id": "controles_camara",  "titulo": "CAMARA"},
				{"id": "controles_manejo",  "titulo": "CONTROLES"}
			]
			for sc in subcats:
				inner.add_child(_make_settings_category_card(sc["titulo"], func():
					_setup_app_settings(_parent, sc["id"])
				))

		"controles_camara":
			vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var cam_subcats := [
				{"id": "controles_camara_camion", "titulo": "VEHICULO"},
				{"id": "controles_camara_pj",     "titulo": "PERSONAJE"}
			]
			for sc in cam_subcats:
				inner.add_child(_make_settings_category_card(sc["titulo"], func():
					_setup_app_settings(_parent, sc["id"])
				))

		"controles_camara_camion", "controles_camara_pj":
			var sm := get_node_or_null("/root/SettingsManager")
			var cfg_cam: Dictionary = sm.call("obtener_config_camara", cfg) if (sm and sm.has_method("obtener_config_camara")) else {}
			var es_camion := (categoria_activa == "controles_camara_camion")

			var guardar_camara := func(key: String, val) -> void:
				var c := ConfigFile.new()
				c.load("user://settings.cfg")
				c.set_value("controles", key, val)
				if key == "sens_camara_pie_pct":
					c.set_value("controles", "sensibilidad_camara", (float(val) / 100.0) * 0.0025)
				c.save("user://settings.cfg")
				if sm and sm.has_method("aplicar_configuracion_camara"):
					sm.call("aplicar_configuracion_camara", c)

			if es_camion:
				var ext_pct := float(cfg_cam.get("sens_vehiculo_ext_pct", int(cfg.get_value("controles", "sens_camara_vehiculo_ext_pct", 75))))
				inner.add_child(_make_settings_slider("SENSIBILIDAD CAMARA CAMION (EXT.)", 10.0, 200.0, 5.0, ext_pct, "%", func(v: float):
					guardar_camara.call("sens_camara_vehiculo_ext_pct", int(v))
				))

				var int_pct := float(cfg_cam.get("sens_vehiculo_int_pct", int(cfg.get_value("controles", "sens_camara_vehiculo_int_pct", 80))))
				inner.add_child(_make_settings_slider("SENSIBILIDAD CAMARA CABINA (INT.)", 10.0, 200.0, 5.0, int_pct, "%", func(v: float):
					guardar_camara.call("sens_camara_vehiculo_int_pct", int(v))
				))

				var zoom_pct := float(cfg_cam.get("sens_zoom_pct", int(cfg.get_value("controles", "sens_zoom_camara_pct", 100))))
				inner.add_child(_make_settings_slider("SENSIBILIDAD DE ZOOM", 20.0, 200.0, 10.0, zoom_pct, "%", func(v: float):
					guardar_camara.call("sens_zoom_camara_pct", int(v))
				))
			else:
				var pie_pct := float(cfg_cam.get("sens_pie_pct", int(cfg.get_value("controles", "sens_camara_pie_pct", 100))))
				inner.add_child(_make_settings_slider("SENSIBILIDAD CAMARA A PIE", 10.0, 200.0, 5.0, pie_pct, "%", func(v: float):
					guardar_camara.call("sens_camara_pie_pct", int(v))
				))

			var fov_val := float(cfg_cam.get("fov", float(cfg.get_value("controles", "camara_fov", 72))))
			inner.add_child(_make_settings_slider("CAMPO DE VISION (FOV)", 55.0, 90.0, 5.0, fov_val, "°", func(v: float):
				guardar_camara.call("camara_fov", int(v))
			))

			inner.add_child(_make_settings_toggle("INVERTIR EJE VERTICAL (Y)", bool(cfg_cam.get("invertir_y", false)), func(on: bool):
				guardar_camara.call("camara_invertir_y", on)
			))

			if es_camion:
				inner.add_child(_make_settings_toggle("INERCIA SUAVE DE CAMARA", bool(cfg_cam.get("inercia", true)), func(on: bool):
					guardar_camara.call("camara_inercia", on)
				))

				inner.add_child(_make_settings_toggle("AUTO-CENTRAR CAMARA CAMION", bool(cfg_cam.get("auto_centrado", false)), func(on: bool):
					guardar_camara.call("camara_auto_centrado", on)
				))
			else:
				inner.add_child(_make_settings_button("ALTERNAR 1A / 3A PERSONA", func():
					var es_1p: bool = bool(player.get("_primera_persona")) if player else bool(cfg_cam.get("pj_primera_persona", true))
					var nuevo_1p := not es_1p
					guardar_camara.call("pj_primera_persona", nuevo_1p)
					notificar("Cámara del personaje: " + ("1ª persona" if nuevo_1p else "3ª persona"), "exito")
				))

			inner.add_child(_make_settings_button("RESTABLECER CAMARA POR DEFECTO", func():
				if sm and sm.has_method("restablecer_config_camara"):
					sm.call("restablecer_config_camara")
				notificar("Configuración de cámara restablecida", "exito")
				call_deferred("_setup_app_settings", _parent, categoria_activa)
			))

		"controles_manejo":
			var sm := get_node_or_null("/root/SettingsManager")
			var guardar_control := func(key: String, val) -> void:
				var c := ConfigFile.new()
				c.load("user://settings.cfg")
				c.set_value("controles", key, val)
				c.save("user://settings.cfg")
				if sm and sm.has_method("aplicar_controles_en_vivo"):
					sm.call("aplicar_controles_en_vivo", c)
				elif sm and sm.has_method("apply_all_settings"):
					sm.call("apply_all_settings")

			var sv := float(cfg.get_value("controles", "sensibilidad_volante", 150))
			inner.add_child(_make_settings_slider("SENSIBILIDAD DEL VOLANTE", 50.0, 300.0, 10.0, sv, "%", func(v: float):
				guardar_control.call("sensibilidad_volante", int(v))
			))

			var s_dir := float(cfg.get_value("controles", "suavizado_direccion", 10.0))
			inner.add_child(_make_settings_slider("SUAVIZADO DE DIRECCION", 1.0, 25.0, 0.5, s_dir, "", func(v: float):
				guardar_control.call("suavizado_direccion", v)
			))

			var r_vol := float(cfg.get_value("controles", "retorno_volante", 3.5))
			inner.add_child(_make_settings_slider("FUERZA DE AUTOCENTRADO", 1.0, 10.0, 0.5, r_vol, "", func(v: float):
				guardar_control.call("retorno_volante", v)
			))

			var s_ped := float(cfg.get_value("controles", "suavizado_pedales", 3.5))
			inner.add_child(_make_settings_slider("SUAVIZADO DE PEDALES", 1.0, 10.0, 0.5, s_ped, "", func(v: float):
				guardar_control.call("suavizado_pedales", v)
			))

			var modo_pc_act: bool = bool(cfg.get_value("controles", "modo_pc", false))
			var escala_atajos_pct: float = clampf(float(cfg.get_value("controles", "escala_atajos_pc", 1.0)) * 100.0, 60.0, 160.0)
			var card_atajos_pc: Control = _make_settings_slider("TAMAÑO DE ATAJOS PC", 60.0, 160.0, 5.0, escala_atajos_pct, "%", func(v: float):
				guardar_control.call("escala_atajos_pc", v / 100.0)
			)
			card_atajos_pc.visible = modo_pc_act

			inner.add_child(_make_settings_toggle("MODO PC (SIN TACTIL)", modo_pc_act, func(on: bool):
				card_atajos_pc.visible = on
				guardar_control.call("modo_pc", on)
			))
			inner.add_child(card_atajos_pc)

			inner.add_child(_make_settings_button("RESTABLECER CONTROLES POR DEFECTO", func():
				if sm and sm.has_method("restablecer_controles"):
					sm.call("restablecer_controles")
				notificar("Controles restablecidos por defecto", "exito")
				call_deferred("_setup_app_settings", _parent, "controles_manejo")
			))

		"partida":
			inner.add_child(_make_settings_button("CHAT GLOBAL Y PRIVADO", func():
				var ms = get_node_or_null("/root/MenuSystem")
				if ms and ms.has_method("abrir_chat"):
					ms.abrir_chat()
			))
			inner.add_child(_make_settings_button("COMUNIDAD Y AMIGOS", func():
				var ms = get_node_or_null("/root/MenuSystem")
				if ms and ms.has_method("abrir_comunidad"):
					ms.abrir_comunidad()
			))
			inner.add_child(_make_settings_button("GUARDAR PARTIDA", func():
				var datos = get_node_or_null("/root/DatosUsuario")
				if datos and datos.has_method("save_local"):
					datos.save_local(true)
					notificar("Partida guardada exitosamente", "exito")
			))
			inner.add_child(_make_settings_button("SALIR AL MENU PRINCIPAL", func():
				get_tree().paused = false
				var menu_path = "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"
				if ResourceLoader.exists(menu_path):
					get_tree().change_scene_to_file(menu_path)
				else:
					get_tree().quit()
			))

func _make_settings_card_shell() -> Dictionary:
	var font_moderniz: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null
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

	var st_hover := st.duplicate() as StyleBoxFlat
	st_hover.bg_color = Color(0.13, 0.15, 0.18, 0.95)
	st_hover.border_color = Color(0.88, 0.68, 0.28, 0.92)
	card.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	hbox.mouse_filter = Control.MOUSE_FILTER_PASS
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
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	hbox.add_child(body)

	return {"card": card, "hbox": hbox, "body": body, "st": st, "st_hover": st_hover, "font": font_moderniz}

func _make_settings_category_card(titulo: String, on_press: Callable) -> Control:
	var font_moderniz: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 104)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL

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

	var st_hover := st.duplicate() as StyleBoxFlat
	st_hover.bg_color = Color(0.13, 0.15, 0.18, 0.95)
	st_hover.border_color = Color(0.88, 0.68, 0.28, 0.92)
	card.add_theme_stylebox_override("panel", st)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(hbox)

	var accent_bar := ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(4, 42)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.color = Color(0.88, 0.68, 0.28, 0.92)
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(accent_bar)

	var lbl_t := Label.new()
	lbl_t.text = titulo
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if font_moderniz:
		lbl_t.add_theme_font_override("font", font_moderniz)
	lbl_t.add_theme_font_size_override("font_size", 34)
	lbl_t.add_theme_color_override("font_color", C_TEXT)
	hbox.add_child(lbl_t)

	var arrow := Label.new()
	arrow.text = ">"
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if font_moderniz:
		arrow.add_theme_font_override("font", font_moderniz)
	arrow.add_theme_font_size_override("font_size", 34)
	arrow.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.92))
	hbox.add_child(arrow)

	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", st_hover))
	btn.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", st))
	btn.pressed.connect(on_press)
	card.add_child(btn)
	return card

func _make_settings_chip_card(titulo: String, opciones: Array, activo_idx: int, on_select: Callable) -> Control:
	var sh := _make_settings_card_shell()
	var card: PanelContainer = sh["card"]
	var body: VBoxContainer = sh["body"]
	var font_moderniz: Font = sh["font"]

	var lbl := Label.new()
	lbl.text = titulo
	if font_moderniz:
		lbl.add_theme_font_override("font", font_moderniz)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", C_TEXT)
	body.add_child(lbl)
	body.add_child(_make_settings_chip_row(opciones, activo_idx, on_select))
	return card

func _make_settings_slider(titulo: String, min_v: float, max_v: float, step_v: float, val_inicial: float, sufijo: String, on_change: Callable) -> Control:
	var sh := _make_settings_card_shell()
	var card: PanelContainer = sh["card"]
	var body: VBoxContainer = sh["body"]
	var font_moderniz: Font = sh["font"]

	var lbl := Label.new()
	var fmt_val := str(int(round(val_inicial))) + sufijo if sufijo != "" else str(snapped(val_inicial, 0.0001))
	lbl.text = "%s: %s" % [titulo, fmt_val]
	if font_moderniz:
		lbl.add_theme_font_override("font", font_moderniz)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", C_TEXT)
	body.add_child(lbl)

	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = clampf(val_inicial, min_v, max_v)
	s.custom_minimum_size = Vector2(0, 56)
	s.focus_mode = Control.FOCUS_NONE

	var sb_sl := StyleBoxFlat.new()
	sb_sl.bg_color = Color(0.05, 0.06, 0.08, 0.95)
	sb_sl.set_corner_radius_all(12)
	sb_sl.content_margin_top = 12
	sb_sl.content_margin_bottom = 12

	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.68, 0.28, 0.95)
	sb_fill.set_corner_radius_all(12)
	sb_fill.content_margin_top = 12
	sb_fill.content_margin_bottom = 12

	var grab_tex := _crear_grabber_ajustes(22)
	s.add_theme_icon_override("grabber", grab_tex)
	s.add_theme_icon_override("grabber_highlight", grab_tex)
	s.add_theme_stylebox_override("slider", sb_sl)
	s.add_theme_stylebox_override("grabber_area", sb_fill)
	s.add_theme_stylebox_override("grabber_area_highlight", sb_fill)
	s.value_changed.connect(func(v: float):
		var txt := str(int(round(v))) + sufijo if sufijo != "" else str(snapped(v, 0.0001))
		lbl.text = "%s: %s" % [titulo, txt]
		on_change.call(v)
	)
	body.add_child(s)
	return card

func _make_settings_toggle(titulo: String, estado_inicial: bool, on_toggle: Callable) -> Control:
	var sh := _make_settings_card_shell()
	var card: PanelContainer = sh["card"]
	var hbox: HBoxContainer = sh["hbox"]
	var body: VBoxContainer = sh["body"]
	var st: StyleBoxFlat = sh["st"]
	var font_moderniz: Font = sh["font"]

	var lbl := Label.new()
	lbl.text = titulo
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if font_moderniz:
		lbl.add_theme_font_override("font", font_moderniz)
	lbl.add_theme_font_size_override("font_size", 26)
	lbl.add_theme_color_override("font_color", C_TEXT)
	body.add_child(lbl)

	var track := Panel.new()
	track.custom_minimum_size = Vector2(88, 46)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(track)

	var knob := Panel.new()
	knob.custom_minimum_size = Vector2(36, 36)
	knob.size = Vector2(36, 36)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(knob)

	var btn := Button.new()
	btn.flat = true
	btn.toggle_mode = true
	btn.button_pressed = estado_inicial
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(btn)

	var actualizar_visual := func(on: bool):
		var sb_tr := StyleBoxFlat.new()
		sb_tr.set_corner_radius_all(23)
		sb_tr.set_border_width_all(2)
		var sb_kn := StyleBoxFlat.new()
		sb_kn.set_corner_radius_all(18)
		if on:
			sb_tr.bg_color = Color(0.88, 0.68, 0.28, 0.92)
			sb_tr.border_color = Color(0.98, 0.82, 0.42, 1.0)
			sb_kn.bg_color = Color(0.06, 0.07, 0.08, 1.0)
			knob.position = Vector2(46, 5)
			st.border_color = Color(0.88, 0.68, 0.28, 0.55)
		else:
			sb_tr.bg_color = Color(0.06, 0.07, 0.09, 0.95)
			sb_tr.border_color = Color(0.78, 0.81, 0.85, 0.28)
			sb_kn.bg_color = Color(0.78, 0.81, 0.85, 0.85)
			knob.position = Vector2(6, 5)
			st.border_color = Color(0.78, 0.81, 0.85, 0.22)
		track.add_theme_stylebox_override("panel", sb_tr)
		knob.add_theme_stylebox_override("panel", sb_kn)

	actualizar_visual.call(estado_inicial)
	btn.toggled.connect(func(on: bool):
		actualizar_visual.call(on)
		on_toggle.call(on)
	)
	return card

func _crear_grabber_ajustes(radio: int) -> ImageTexture:
	var sz := radio * 2
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(radio, radio)
	for x in range(sz):
		for y in range(sz):
			var d := c.distance_to(Vector2(x, y))
			if d <= radio:
				var a := clampf(radio - d, 0.0, 1.0)
				if d > radio - 3.5:
					img.set_pixel(x, y, Color(0.98, 0.84, 0.48, a))
				else:
					img.set_pixel(x, y, Color(0.88, 0.68, 0.28, a))
	return ImageTexture.create_from_image(img)

func _make_settings_chip_row(opciones: Array, activo_idx: int, on_select: Callable) -> HBoxContainer:
	var font_moderniz: Font = load("res://recursos/fonts/Moderniz.otf") if ResourceLoader.exists("res://recursos/fonts/Moderniz.otf") else null
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	var botones: Array[Button] = []
	var aplicar_estilos := func(sel: int):
		for i in range(botones.size()):
			var b := botones[i]
			var st := StyleBoxFlat.new()
			st.set_corner_radius_all(10)
			if i == sel:
				st.bg_color = Color(0.88, 0.68, 0.28, 0.92)
				b.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0))
			else:
				st.bg_color = Color(0.09, 0.10, 0.12, 0.90)
				st.set_border_width_all(1)
				st.border_color = Color(0.78, 0.81, 0.85, 0.22)
				b.add_theme_color_override("font_color", C_TEXT)
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
			b.add_theme_stylebox_override("pressed", st)
	for i in range(opciones.size()):
		var b := Button.new()
		b.text = str(opciones[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 72)
		b.focus_mode = Control.FOCUS_NONE
		if font_moderniz:
			b.add_theme_font_override("font", font_moderniz)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func():
			aplicar_estilos.call(i)
			on_select.call(i)
		)
		botones.append(b)
		hbox.add_child(b)
	aplicar_estilos.call(clampi(activo_idx, 0, max(0, opciones.size() - 1)))
	return hbox

func _make_settings_section(title: String) -> VBoxContainer:
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	var lbl = Label.new()
	lbl.text = title.to_upper()
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	vbox.add_child(lbl)
	return vbox

func _make_settings_button(text_: String, action: Callable) -> Control:
	return _make_settings_category_card(text_, action)

# ═════════════════════════════════════════════════════════════════════════════
#  UTILIDADES
# ═════════════════════════════════════════════════════════════════════════════
func _make_app_header(title: String, _accent: Color, back_text: String, back_action: Callable) -> Control:
	var hdr = MarginContainer.new()
	hdr.custom_minimum_size = Vector2(0, 62)
	hdr.add_theme_constant_override("margin_left",  14)
	hdr.add_theme_constant_override("margin_right", 14)
	hdr.add_theme_constant_override("margin_top",   10)
	hdr.add_theme_constant_override("margin_bottom",6)

	var hbox = HBoxContainer.new()
	hdr.add_child(hbox)

	var back = Button.new()
	back.text = back_text
	back.custom_minimum_size = Vector2(130, 42)
	if _font: back.add_theme_font_override("font", _font)
	back.add_theme_font_size_override("font_size", 16)
	back.add_theme_color_override("font_color", Color(0.90, 0.92, 0.95, 1.0))
	
	var b_st = StyleBoxFlat.new()
	b_st.content_margin_left = 10.0; b_st.content_margin_top = 6.0
	b_st.content_margin_right = 12.0; b_st.content_margin_bottom = 6.0
	b_st.bg_color = Color(0.08, 0.09, 0.11, 0.78)
	b_st.border_width_left = 1; b_st.border_width_top = 1
	b_st.border_width_right = 1; b_st.border_width_bottom = 1
	b_st.border_color = Color(0.78, 0.81, 0.85, 0.22)
	b_st.corner_radius_top_left = 8; b_st.corner_radius_top_right = 8
	b_st.corner_radius_bottom_left = 8; b_st.corner_radius_bottom_right = 8
	b_st.shadow_color = Color(0, 0, 0, 0.35); b_st.shadow_size = 5
	var b_sth = b_st.duplicate() as StyleBoxFlat
	b_sth.bg_color = Color(0.14, 0.16, 0.19, 0.90)
	b_sth.border_color = Color(0.85, 0.88, 0.92, 0.42)
	back.add_theme_stylebox_override("normal", b_st)
	back.add_theme_stylebox_override("hover", b_sth)
	back.add_theme_stylebox_override("pressed", b_sth)
	back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back.pressed.connect(back_action)
	hbox.add_child(back)

	var fill = Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(fill)

	var title_lbl = Label.new()
	title_lbl.text = title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font: title_lbl.add_theme_font_override("font", _font)
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	hbox.add_child(title_lbl)

	var fill2 = Control.new()
	fill2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(fill2)

	return hdr

# ═════════════════════════════════════════════════════════════════════════════
#  CONTROL DE APPS Y ANIMACION
# ═════════════════════════════════════════════════════════════════════════════
func _switch_app(app_name: String) -> void:
	if app_name == "_back" or app_name == "_close":
		return
	if app_name != "jobs" and is_horizontal:
		toggle_phone_orientation(false)
	if app_name == "soporte":
		_actualizar_datos_soporte()
		_soporte_unread_count = 0
		_actualizar_notificaciones_soporte()
	current_app = app_name
	_update_app_visibility()
	_show_app_splash(app_name)

func _actualizar_datos_soporte() -> void:
	if Engine.is_editor_hint():
		return
	if is_instance_valid(app_container_support):
		if app_container_support.has_method("asignar_actividades_recientes"):
			app_container_support.call("asignar_actividades_recientes", bank_transactions)

func _show_app_splash(app_name: String) -> void:
	if app_name == "home" or not screen_panel:
		return
		
	var logo_rect: TextureRect = null
	var logo_emoji: Label = null
	var app_title: Label = null
		
	if not splash_screen:
		splash_screen = Panel.new()
		splash_screen.name = "SplashScreen"
		screen_panel.add_child(splash_screen)
		splash_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		
		var sp_style = StyleBoxFlat.new()
		sp_style.bg_color = Color(0.055, 0.062, 0.078, 0.96)
		sp_style.corner_radius_top_left = 24
		sp_style.corner_radius_top_right = 24
		sp_style.corner_radius_bottom_left = 24
		sp_style.corner_radius_bottom_right = 24
		splash_screen.add_theme_stylebox_override("panel", sp_style)
		
		var center = CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		splash_screen.add_child(center)
		
		var logo_box = VBoxContainer.new()
		logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
		logo_box.add_theme_constant_override("separation", 18)
		center.add_child(logo_box)
		
		logo_rect = TextureRect.new()
		logo_rect.name = "LogoRect"
		logo_rect.custom_minimum_size = Vector2(132, 132)
		logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_box.add_child(logo_rect)
		
		logo_emoji = Label.new()
		logo_emoji.name = "LogoEmoji"
		logo_emoji.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		logo_emoji.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		logo_emoji.add_theme_font_size_override("font_size", 84)
		logo_box.add_child(logo_emoji)
		
		app_title = Label.new()
		app_title.name = "AppTitle"
		app_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		app_title.add_theme_font_size_override("font_size", 22)
		app_title.add_theme_color_override("font_color", Color(0.86, 0.89, 0.94, 0.92))
		if _font:
			app_title.add_theme_font_override("font", _font)
		logo_box.add_child(app_title)

	screen_panel.move_child(splash_screen, screen_panel.get_child_count() - 1)
	if is_instance_valid(_control_center):
		screen_panel.move_child(_control_center, screen_panel.get_child_count() - 1)
	splash_screen.visible = true
	splash_screen.modulate.a = 1.0
	splash_screen.pivot_offset = splash_screen.size * 0.5
	splash_screen.scale = Vector2(0.92, 0.92)

	logo_rect = splash_screen.find_child("LogoRect", true, false) as TextureRect
	logo_emoji = splash_screen.find_child("LogoEmoji", true, false) as Label
	app_title = splash_screen.find_child("AppTitle", true, false) as Label
	
	if logo_rect: logo_rect.visible = false
	if logo_emoji: logo_emoji.visible = false
	
	var app_icon = ""
	var app_label = ""
	var emoji_color = Color.WHITE
	
	match app_name:
		"waze":
			app_icon = "res://recursos/iconos app/app_mapa.svg"
			app_label = "GPS WAZE"
		"bank":
			app_icon = "res://recursos/iconos app/app_banco.svg"
			app_label = "BANCO NT"
		"fletes":
			app_icon = "res://recursos/iconos app/app_fletes.svg"
			app_label = "FLETES NT"
			emoji_color = NEQUI_BLUE_PRIMARY
		"music":
			app_icon = "res://recursos/iconos app/app_musica.svg"
			app_label = "NT MUSICA"
		"garage":
			app_icon = "res://recursos/iconos app/app_garaje.svg"
			app_label = "GARAGE"
			emoji_color = C_ORANGE
		"jobs":
			app_icon = "res://recursos/iconos app/app_fletes.svg"
			app_label = "TRABAJOS Y LICENCIAS"
			emoji_color = Color(0.12, 0.64, 0.88)
		"missions":
			app_icon = "res://recursos/iconos app/app_misiones.svg"
			app_label = "MISIONES"
			emoji_color = C_AMBER
		"soporte":
			app_icon = "res://recursos/iconos app/app_soporte.svg"
			app_label = "SOPORTE EN VIVO"
			emoji_color = Color(1.0, 0.45, 0.0)
		"settings":
			app_icon = "res://recursos/iconos app/app_ajustes.svg"
			app_label = "AJUSTES"
		"drone":
			app_icon = "res://recursos/iconos app/app_dron.svg"
			app_label = "DRON AEREO CINE"
		"gallery":
			app_icon = "res://recursos/iconos app/app_galeria.svg"
			app_label = "GALERIA AEREA"
		"videos":
			app_icon = "res://recursos/iconos app/app_videos.svg"
			app_label = "PLAY NT"
			
	if app_title: app_title.text = app_label
	
	if app_icon.begins_with("res://"):
		if logo_rect:
			logo_rect.texture = load(app_icon) as Texture2D
			logo_rect.visible = true
	else:
		if logo_emoji:
			logo_emoji.text = app_icon
			logo_emoji.add_theme_color_override("font_color", emoji_color)
			logo_emoji.visible = true
		
	var tw = create_tween()
	tw.tween_property(splash_screen, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_property(splash_screen, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): splash_screen.visible = false)

func _update_app_visibility() -> void:
	if app_container_home:     app_container_home.visible     = (current_app == "home")
	if app_container_waze:     app_container_waze.visible     = (current_app == "waze")
	if app_container_settings: app_container_settings.visible = (current_app == "settings")
	if app_container_bank:
		app_container_bank.visible = (current_app == "bank")
		if app_container_bank.visible:
			_setup_app_bank(null)
	if app_container_fletes:
		app_container_fletes.visible = (current_app == "fletes")
		if app_container_fletes.visible:
			_setup_app_fletes(null)
	if app_container_music:    app_container_music.visible    = (current_app == "music")
	if app_container_garage:   app_container_garage.visible   = (current_app == "garage")
	if app_container_jobs:     app_container_jobs.visible     = (current_app == "jobs")
	var tablet_activa := is_open or (Engine.is_editor_hint() and mostrar_en_editor)
	if app_container_missions:
		app_container_missions.visible = tablet_activa and (current_app == "missions")
		if app_container_missions.visible and app_container_missions.has_method("actualizar_lista"):
			app_container_missions.call("actualizar_lista")
	if app_container_support:
		app_container_support.visible = tablet_activa and (current_app == "soporte")
		app_container_support.mouse_filter = Control.MOUSE_FILTER_STOP if app_container_support.visible else Control.MOUSE_FILTER_IGNORE
	if app_container_drone:
		app_container_drone.visible = tablet_activa and (current_app == "drone")
		app_container_drone.mouse_filter = Control.MOUSE_FILTER_STOP if app_container_drone.visible else Control.MOUSE_FILTER_IGNORE
	if app_container_gallery:
		app_container_gallery.visible = tablet_activa and (current_app == "gallery")
		app_container_gallery.mouse_filter = Control.MOUSE_FILTER_STOP if app_container_gallery.visible else Control.MOUSE_FILTER_IGNORE
		if app_container_gallery.visible and app_container_gallery.has_method("actualizar_galeria"):
			app_container_gallery.call("actualizar_galeria")
	if app_container_videos:
		app_container_videos.visible = tablet_activa and (current_app == "videos")
		app_container_videos.mouse_filter = Control.MOUSE_FILTER_STOP if app_container_videos.visible else Control.MOUSE_FILTER_IGNORE

	if is_instance_valid(phone_frame):
		phone_frame.visible = tablet_activa and (current_app != "missions")
	if is_instance_valid(_back_pill_btn):
		_back_pill_btn.visible = tablet_activa and (current_app != "home") and (current_app != "missions")
	if current_app == "home" and is_instance_valid(_home_money_label) and not Engine.is_editor_hint() and DatosUsuario:
		_home_money_label.text = _formatear_pesos_colombianos(int(DatosUsuario.dinero))

	_actualizar_material_carreteras(current_app == "waze")
	_actualizar_minimap_viewport_state()
	if current_app == "waze" and is_instance_valid(_waze_map_view):
		if _waze_map_view.has_method("forzar_reescaneo"):
			_waze_map_view.call("forzar_reescaneo")
		if is_instance_valid(_waze_map_name_label):
			_waze_map_name_label.text = _obtener_nombre_mapa_actual()

	if current_app == "bank" and DatosUsuario:
		if bank_money_label:    bank_money_label.text    = _formatear_pesos_colombianos(DatosUsuario.dinero)
		if bank_emeralds_label: bank_emeralds_label.text = "💎 " + str(DatosUsuario.esmeraldas) + " Esmeraldas"

func _actualizar_minimap_viewport_state() -> void:
	if is_instance_valid(minimap_viewport):
		if is_open and current_app == "waze":
			minimap_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		else:
			minimap_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func toggle_phone() -> void:
	if is_open: close_phone()
	else:       open_phone()

func open_phone() -> void:
	is_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(_tablet_backdrop):
		_tablet_backdrop.visible = true
		_tablet_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw_bg = create_tween()
		tw_bg.tween_property(_tablet_backdrop, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_instance_valid(phone_frame):
		phone_frame.mouse_filter = Control.MOUSE_FILTER_STOP
		phone_frame.visible = true
		_actualizar_posicion_tableta()
		phone_frame.pivot_offset = phone_frame.size / 2.0
		phone_frame.scale = Vector2(0.88, 0.88)
		phone_frame.modulate.a = 0.0
		var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(phone_frame, "scale", Vector2(1.0, 1.0), 0.34)
		tw.tween_property(phone_frame, "modulate:a", 1.0, 0.24)
		
	_switch_app("home")
	_actualizar_estilo_hud_boton(true)
	_actualizar_minimap_viewport_state()
	_actualizar_ui_bateria(true)

	var DU = get_node_or_null("/root/DatosUsuario")
	if DU and not DU.tutorial_celular_completado:
		await get_tree().process_frame
		await get_tree().process_frame
		_launch_tutorial_celular()

func _launch_tutorial_celular() -> void:
	if get_node_or_null("TutorialCelular"):
		return
	var tutorial_script = load("res://codigo/celular/TutorialCelular.gd")
	if not tutorial_script:
		push_warning("[CelularUI] No se encontro TutorialCelular.gd")
		return
	var tutorial = tutorial_script.new()
	tutorial.name = "TutorialCelular"
	add_child(tutorial)

func close_phone() -> void:
	is_open = false
	get_tree().paused = false
	_actualizar_minimap_viewport_state()
	
	# BUG-006 FIX: Desactivar captura de toques fantasma de inmediato en todos los contenedores
	if is_instance_valid(phone_frame):
		phone_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(app_container_missions):
		app_container_missions.visible = false
		app_container_missions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(app_container_support):
		app_container_support.visible = false
		app_container_support.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(app_container_drone):
		app_container_drone.visible = false
		app_container_drone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(app_container_gallery):
		app_container_gallery.visible = false
		app_container_gallery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(app_container_videos):
		app_container_videos.visible = false
		app_container_videos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(splash_screen):
		splash_screen.visible = false
		splash_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	current_app = "home"
	
	if is_horizontal:
		toggle_phone_orientation(false)
	if _cc_open:
		_toggle_control_center(false)
	if is_instance_valid(_tablet_backdrop):
		_tablet_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw_bg = create_tween()
		tw_bg.tween_property(_tablet_backdrop, "modulate:a", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_bg.chain().tween_callback(func():
			if not is_open and is_instance_valid(_tablet_backdrop):
				_tablet_backdrop.visible = false
		)
	if is_instance_valid(phone_frame):
		phone_frame.pivot_offset = phone_frame.size / 2.0
		var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(phone_frame, "scale", Vector2(0.88, 0.88), 0.20)
		tw.tween_property(phone_frame, "modulate:a", 0.0, 0.16)
		tw.chain().tween_callback(func():
			if not is_open and is_instance_valid(phone_frame):
				phone_frame.visible = false
		)
	_actualizar_estilo_hud_boton(false)

func _lanzar_dron_desde_tableta(config: Dictionary) -> void:
	if is_instance_valid(_active_drone):
		return
	var dron_script = load("res://codigo/sistemas/dron/DronControlador.gd")
	if not dron_script:
		push_warning("[CelularUI] No se encontro DronControlador.gd")
		return
	close_phone()
	get_tree().paused = false
	var dron = dron_script.new()
	dron.name = "DronAereoActivo"
	if dron.has_method("inicializar"):
		dron.call("inicializar", player, self, config)
	var parent_3d: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	parent_3d.add_child(dron)
	_active_drone = dron
	if dron.has_signal("dron_aterrizado"):
		dron.connect("dron_aterrizado", func(media_nueva: bool):
			_active_drone = null
			get_tree().paused = false
			if is_instance_valid(open_button):
				open_button.visible = true
			if media_nueva and is_instance_valid(app_container_gallery):
				if app_container_gallery.has_method("actualizar_galeria"):
					app_container_gallery.call("actualizar_galeria")
		)

func _actualizar_posicion_tableta() -> void:
	if not is_instance_valid(phone_frame):
		return
	var vp_size: Vector2
	if Engine.is_editor_hint():
		vp_size = Vector2(2392.0, 1080.0)
	else:
		var vp_rect = get_viewport().get_visible_rect()
		vp_size = vp_rect.size

	if vp_size.x <= 0 or vp_size.y <= 0:
		vp_size = Vector2(2392.0, 1080.0)

	_last_vp_size = vp_size

	# Tableta moderna amplia (94% de ancho y 90% de alto de la pantalla)
	var target_w = clamp(vp_size.x * 0.94, 1280.0, 1720.0)
	var target_h = clamp(vp_size.y * 0.90, 760.0, 1040.0)
	if vp_size.x < 1320.0 and not Engine.is_editor_hint():
		target_w = max(340.0, vp_size.x - 30.0)
	if vp_size.y < 780.0 and not Engine.is_editor_hint():
		target_h = max(500.0, vp_size.y - 30.0)

	phone_frame.custom_minimum_size = Vector2(target_w, target_h)
	phone_frame.size = Vector2(target_w, target_h)
	phone_frame.position = (vp_size - Vector2(target_w, target_h)) / 2.0
	phone_frame.pivot_offset = Vector2(target_w, target_h) / 2.0

# ═════════════════════════════════════════════════════════════════════════════
#  PROCESS  — animacion + reloj + camara GPS + reposicion HUD
# ═════════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if mostrar_en_editor and is_instance_valid(phone_frame):
			phone_frame.visible = true
			phone_frame.modulate.a = 1.0
			phone_frame.scale = Vector2.ONE
			_actualizar_posicion_tableta()
		return

	_actualizar_ui_bateria()

	if is_open:
		_procesar_simulacion_senal(delta)
	_procesar_recordatorios_nequi(delta)

	# Comprobación de cull mask periódica (cada 0.5s) en lugar de cada frame
	_cam_cull_check_timer += delta
	if _cam_cull_check_timer >= 0.5:
		_cam_cull_check_timer = 0.0
		var active_cam = get_viewport().get_camera_3d() if is_inside_tree() else null
		if active_cam and active_cam != minimap_camera:
			if active_cam.cull_mask & 2:
				active_cam.cull_mask = active_cam.cull_mask & ~2

	# Actualizar tamaño del viewport de Waze solo si cambia
	if is_open and current_app == "waze" and minimap_viewport and screen_panel:
		var sp_size := Vector2i(screen_panel.size)
		if sp_size.x > 0 and sp_size.y > 0 and minimap_viewport.size != sp_size:
			minimap_viewport.size = sp_size

	# Reloj de barra de estado: solo actualizar si cambia el minuto
	if is_open and is_instance_valid(status_time_label):
		var t = Time.get_time_dict_from_system()
		if t.minute != _last_minute:
			_last_minute = t.minute
			var time_str: String = "%02d:%02d" % [t.hour, t.minute]
			status_time_label.text = time_str
			if is_instance_valid(_home_clock_label):
				_home_clock_label.text = time_str

	# Reproductor de música
	if music_player:
		var playing_active = music_player.playing and not music_player.stream_paused
		if playing_active:
			var pos = music_player.get_playback_position()
			if is_open and current_app == "music":
				if music_progress_bar:
					music_progress_bar.value = pos
				if t_start:
					t_start.text = _format_time(pos)
		elif not music_player.playing and is_playing_music and not music_player.stream_paused:
			var next_idx = (current_track_idx + 1) % music_tracks.size()
			_load_track(next_idx)

		var target_vol = 0.0
		var target_pitch = 1.0
		if not is_open:
			if not _player_has_headphones():
				target_vol = -24.0 
				target_pitch = 0.82 
			else:
				target_vol = 0.0
				target_pitch = 1.0
		else:
			target_vol = 0.0
			target_pitch = 1.0
			
		music_player.volume_db = lerp(music_player.volume_db, target_vol, delta * 8.0)
		music_player.pitch_scale = lerp(music_player.pitch_scale, target_pitch, delta * 8.0)

		# Animar visualizador SOLO si el celular está abierto y en la app de música
		if is_open and current_app == "music" and visualizer_bars.size() > 0:
			for i in range(visualizer_bars.size()):
				var bar = visualizer_bars[i]
				var target_height = 12.0
				if playing_active:
					var time_scale = Time.get_ticks_msec() * 0.006
					target_height = 10.0 + sin(time_scale + i * 1.3) * 15.0 + randf_range(0.0, 15.0)
					target_height = clamp(target_height, 12.0, 50.0) 
				bar.custom_minimum_size = Vector2(10, lerp(bar.custom_minimum_size.y, target_height, delta * 12.0))

	# ─── LÓGICA DEL MAPA 3D (Solo si el celular está abierto y en Waze) ────────
	if is_open and current_app == "waze" and minimap_camera and player and follow_player_camera:
		var target_node = player
		if player.get("_conduciendo") == true and player.get("_vehiculo_actual") != null:
			target_node = player.get("_vehiculo_actual")
			
		var fwd_dir: Vector3 = -(target_node as Node3D).global_transform.basis.z
		fwd_dir.y = 0.0
		if fwd_dir.length_squared() < 0.001:
			fwd_dir = Vector3.FORWARD
		else:
			fwd_dir = fwd_dir.normalized()

		var vel = target_node.velocity if "velocity" in target_node else (target_node.linear_velocity if "linear_velocity" in target_node else Vector3.ZERO)
		var vel_xz: Vector3 = Vector3(float(vel.x), 0.0, float(vel.z))
		var dir_referencia: Vector3 = fwd_dir
		if vel_xz.length_squared() > 4.0 and vel_xz.dot(fwd_dir) > 0.25:
			dir_referencia = vel_xz.normalized()

		# Camara detras del vehiculo mirando hacia adelante, con zona muerta para no girar bruscamente en medios giros
		var target_heading: float = atan2(-dir_referencia.x, -dir_referencia.z)
		var diff := wrapf(target_heading - _gps_heading, -PI, PI)
		if absf(diff) > deg_to_rad(12.0):
			_gps_heading = wrapf(_gps_heading + diff * clampf(delta * 1.5, 0.0, 1.0), -PI, PI)
		
		var offset_distance := 28.0
		var offset_height := 24.0
		var offset_dir := Vector3(sin(_gps_heading), 0.0, cos(_gps_heading))
		
		var target_pos = target_node.global_position + (offset_dir * offset_distance) + Vector3(0.0, offset_height, 0.0)
		minimap_camera.global_position = minimap_camera.global_position.lerp(target_pos, clampf(delta * 10.0, 0.0, 1.0))

		var look_target = target_node.global_position - (offset_dir * 14.0)
		minimap_camera.look_at(look_target, Vector3.UP)

	# Comprobar llegada al destino final del GPS (Throttling a 4 Hz)
	if is_instance_valid(gps_line) and gps_line.get("active") == true:
		_gps_dest_check_timer += delta
		if _gps_dest_check_timer >= 0.25:
			_gps_dest_check_timer = 0.0
			var check_node = player
			if player.get("_conduciendo") == true and is_instance_valid(player.get("_vehiculo_actual")):
				check_node = player.get("_vehiculo_actual")
			if check_node:
				var target_pos = gps_line.get("target_position")
				var dist = check_node.global_position.distance_to(target_pos)
				if dist <= 10.0: # 10 metros
					gps_line.call("clear_route")
					gps_line.set("active", false)
					if is_instance_valid(search_line_edit):
						search_line_edit.text = "Llegaste a tu destino"
					if is_instance_valid(_linea_gps_borde_2d):
						_linea_gps_borde_2d.clear_points()
					if is_instance_valid(linea_gps_2d):
						linea_gps_2d.clear_points()
					if is_instance_valid(dest_marker_2d):
						dest_marker_2d.visible = false
					notificar("¡Llegaste a tu destino!", "exito")

	# ─── PROYECCIÓN DE RUTA 3D A LÍNEA 2D (Solo si el celular está abierto y en Waze) ────
	if is_open and current_app == "waze" and is_instance_valid(linea_gps_2d) and is_instance_valid(minimap_camera):
		_gps_update_timer += delta
		if _gps_update_timer >= GPS_UPDATE_INTERVAL:
			_gps_update_timer = 0.0
			_actualizar_red_vial_waze_2d()
			linea_gps_2d.clear_points()
			
			var ruta_actual = ruta_activa_3d
			if is_instance_valid(gps_line) and gps_line.get("active") == true:
				var path_3d = gps_line.get("last_path")
				if path_3d and not path_3d.is_empty():
					ruta_actual = path_3d
					
			if not ruta_actual.is_empty():
				for i in range(ruta_actual.size()):
					var p_a: Vector3 = ruta_actual[i]
					if i < ruta_actual.size() - 1:
						var p_b: Vector3 = ruta_actual[i + 1]
						var seg_len := p_a.distance_to(p_b)
						var pasos := maxi(1, int(ceil(seg_len / 8.0)))
						for s in range(pasos):
							var pt := p_a.lerp(p_b, float(s) / float(pasos))
							if not minimap_camera.is_position_behind(pt):
								linea_gps_2d.add_point(minimap_camera.unproject_position(pt))
					else:
						if not minimap_camera.is_position_behind(p_a):
							linea_gps_2d.add_point(minimap_camera.unproject_position(p_a))
				if is_instance_valid(_linea_gps_borde_2d):
					_linea_gps_borde_2d.points = linea_gps_2d.points
				
				if is_instance_valid(dest_marker_2d):
					var final_dest = ruta_actual[ruta_actual.size() - 1]
					var p2d = minimap_camera.unproject_position(final_dest)
					
					if minimap_camera.is_position_behind(final_dest):
						var cam_forward = -minimap_camera.global_transform.basis.z
						var to_dest = (final_dest - minimap_camera.global_position).normalized()
						var reflected = cam_forward + to_dest * 10.0
						p2d = minimap_camera.unproject_position(minimap_camera.global_position + reflected)
					
					var margin = 18.0
					var screen_size = app_container_waze.size
					if screen_size.x <= 0 or screen_size.y <= 0:
						screen_size = Vector2(400, 700)
					
					var half_size = dest_marker_2d.custom_minimum_size / 2
					var clamped_x = clamp(p2d.x, margin + half_size.x, screen_size.x - margin - half_size.x)
					var clamped_y = clamp(p2d.y, margin + half_size.y, screen_size.y - margin - half_size.y)
					
					dest_marker_2d.position = Vector2(clamped_x, clamped_y) - half_size
					dest_marker_2d.visible = true
			else:
				if is_instance_valid(dest_marker_2d):
					dest_marker_2d.visible = false

		# Marcador 2D del jugador en el GPS
		if is_instance_valid(player_dot_2d) and player:
			var player_world_pos = player.global_position
			if player.get("_conduciendo") == true and is_instance_valid(player.get("_vehiculo_actual")):
				player_world_pos = player.get("_vehiculo_actual").global_position
			if not minimap_camera.is_position_behind(player_world_pos):
				var dot_2d = minimap_camera.unproject_position(player_world_pos)
				player_dot_2d.position = dot_2d - player_dot_2d.custom_minimum_size / 2
				player_dot_2d.visible = true
			else:
				player_dot_2d.visible = false
	else:
		_gps_update_timer = 0.0
		if is_instance_valid(player_dot_2d):
			player_dot_2d.visible = false

	# Coordenadas reales y sincronización de ruta en Waze (GPSMapView2D)
	if is_open and player and current_app == "waze":
		var ref_pos_w: Vector3 = player.global_position
		if player.get("_conduciendo") == true and is_instance_valid(player.get("_vehiculo_actual")):
			var vw = player.get("_vehiculo_actual")
			if vw is Node3D:
				ref_pos_w = (vw as Node3D).global_position
		if is_instance_valid(_waze_coords_label):
			_waze_coords_label.text = "X %d m · Z %d m" % [int(round(ref_pos_w.x)), int(round(ref_pos_w.z))]
		if is_instance_valid(_waze_map_view) and gps_line and gps_line.active and not gps_line.last_path.is_empty():
			if ruta_activa_3d.is_empty():
				ruta_activa_3d = gps_line.last_path
				if _waze_map_view.has_method("establecer_ruta_3d"):
					_waze_map_view.call("establecer_ruta_3d", gps_line.last_path)

	_reposicionar_boton_celular()

func _reposicionar_boton_celular() -> void:
	pass

var _carreteras_minimapa_configuradas: bool = false

func _configurar_carreteras_minimapa() -> void:
	if _carreteras_minimapa_configuradas:
		return
	_carreteras_minimapa_configuradas = true

	var root_scene = get_tree().current_scene
	if not root_scene:
		return
	
	var mat_gris = StandardMaterial3D.new()
	mat_gris.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat_gris.albedo_color = Color(0.24, 0.26, 0.30, 1.0) 

	# 1. Buscar nodos con nombre 'gps' (como el NavigationRegion3D) y procesar todas sus meshes hijas
	var nodos_gps: Array[Node] = []
	_buscar_nodos_por_nombre_flexible(root_scene, "gps", nodos_gps)
	
	var duplicados_count = 0
	for nodo_gps in nodos_gps:
		var meshes: Array[MeshInstance3D] = []
		_obtener_meshes_recursivo(nodo_gps, meshes)
		for mesh in meshes:
			_duplicar_carretera_para_minimapa(mesh, mat_gris)
			duplicados_count += 1
			
	# 2. Si no se encontró nada bajo el nodo GPS, buscamos nodos que contengan "carretera" o RoadSegment en su nombre/tipo
	if duplicados_count == 0:
		var carreteras: Array[Node] = []
		_buscar_nodos_por_nombre_flexible(root_scene, "carretera", carreteras)
		for rc in root_scene.find_children("*", "RoadContainer", true, false):
			carreteras.append(rc)
		for nodo_carretera in carreteras:
			_duplicar_carretera_para_minimapa(nodo_carretera, mat_gris)

func _buscar_nodos_por_nombre_flexible(node: Node, target_name: String, result: Array[Node]) -> void:
	var n_name := node.name.to_lower()
	if n_name == target_name or n_name.contains(target_name):
		result.append(node)
	for child in node.get_children():
		_buscar_nodos_por_nombre_flexible(child, target_name, result)

func _obtener_meshes_recursivo(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		_obtener_meshes_recursivo(child, result)

func _duplicar_carretera_para_minimapa(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi = node as MeshInstance3D
		# Evitar duplicar si ya tiene un duplicado para el minimapa
		var ya_duplicado = false
		for child in mi.get_children():
			if child is MeshInstance3D and child.layers == 2:
				ya_duplicado = true
				break
		if not ya_duplicado:
			mi.layers = 1
			# Crear SOLO una malla visual limpia (sin duplicar colisiones ni StaticBody3D a Jolt Physics)
			var duplicado = MeshInstance3D.new()
			duplicado.name = "MinimapLayer2Mesh"
			duplicado.mesh = mi.mesh
			duplicado.skin = mi.skin
			duplicado.skeleton = mi.skeleton
			duplicado.layers = 2
			duplicado.material_override = mat
			mi.add_child(duplicado)
			duplicado.transform = Transform3D.IDENTITY
		return
		
	for child in node.get_children():
		if not child.name.ends_with("@") and not child.get_parent() is MeshInstance3D:
			_duplicar_carretera_para_minimapa(child, mat)

func _actualizar_material_carreteras(_activado: bool) -> void:
	pass

# ═════════════════════════════════════════════════════════════════════════════
#  APP: LICENCIAS & TRABAJOS
# ═════════════════════════════════════════════════════════════════════════════
func _setup_app_jobs(_parent: Control) -> void:
	if not app_container_jobs:
		return

	var bg_panel = app_container_jobs.get_node_or_null("BGPanel") as Panel
	var portrait_view = app_container_jobs.get_node_or_null("PortraitView") as VBoxContainer
	if not portrait_view:
		return
	
	var back = portrait_view.get_node_or_null("Header/HBox/BackButton") as Button
	var title_lbl = portrait_view.get_node_or_null("Header/HBox/TitleLabel") as Label
	var card = portrait_view.get_node_or_null("ContentMargin/ContentVBox/BalanceCard") as Panel
	var card_vbox = card.get_node_or_null("VBox") as VBoxContainer if card else null
	var badge_icon = card_vbox.get_node_or_null("BadgeIcon") as Label if card_vbox else null
	var level_lbl = card_vbox.get_node_or_null("LevelLabel") as Label if card_vbox else null
	var status_lbl = card_vbox.get_node_or_null("StatusLabel") as Label if card_vbox else null
	var ver_btn = portrait_view.get_node_or_null("ContentMargin/ContentVBox/VerContenidoBtn") as Button
	
	var landscape_view = app_container_jobs.get_node_or_null("LandscapeView") as Panel
	var land_vbox = landscape_view.get_node_or_null("LandMargin/LandVBox") as VBoxContainer if landscape_view else null
	var land_title = land_vbox.get_node_or_null("TopHBox/TitleLabel") as Label if land_vbox else null
	var cerrar_btn = land_vbox.get_node_or_null("TopHBox/CerrarBtn") as Button if land_vbox else null
	var main_hbox = land_vbox.get_node_or_null("MainHBox") as HBoxContainer if land_vbox else null
	
	var col1 = main_hbox.get_node_or_null("Col1") as VBoxContainer if main_hbox else null
	var col1_title = col1.get_node_or_null("Col1Title") as Label if col1 else null
	
	var col2 = main_hbox.get_node_or_null("Col2") as VBoxContainer if main_hbox else null
	var col2_title = col2.get_node_or_null("Col2Title") as Label if col2 else null

	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.07, 0.09, 0.96)
	bg_style.corner_radius_top_left = 16
	bg_style.corner_radius_top_right = 16
	bg_style.corner_radius_bottom_left = 16
	bg_style.corner_radius_bottom_right = 16
	if bg_panel:
		bg_panel.add_theme_stylebox_override("panel", bg_style)

	if back:
		back.add_theme_font_size_override("font_size", 20)
		back.add_theme_color_override("font_color", Color(0.20, 0.60, 1.00))
		for conn in back.pressed.get_connections():
			back.pressed.disconnect(conn["callable"])
		back.pressed.connect(func(): _switch_app("home"))
	
	if title_lbl:
		title_lbl.add_theme_font_size_override("font_size", 24)
		title_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))

	if card:
		var card_st = StyleBoxFlat.new()
		card_st.bg_color = Color(0.08, 0.09, 0.12, 0.85)
		card_st.corner_radius_top_left = 12; card_st.corner_radius_top_right = 12
		card_st.corner_radius_bottom_left = 12; card_st.corner_radius_bottom_right = 12
		card_st.border_width_left = 1; card_st.border_width_top = 1
		card_st.border_width_right = 1; card_st.border_width_bottom = 1
		card_st.border_color = Color(0.78, 0.81, 0.85, 0.20)
		card_st.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
		card_st.shadow_size = 8
		card.add_theme_stylebox_override("panel", card_st)

	if badge_icon:
		badge_icon.add_theme_font_size_override("font_size", 48)
	if level_lbl:
		level_lbl.add_theme_font_size_override("font_size", 20)
		level_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	if status_lbl:
		status_lbl.add_theme_font_size_override("font_size", 14)
		status_lbl.add_theme_color_override("font_color", C_GREEN)

	if ver_btn:
		var btn_st = StyleBoxFlat.new()
		btn_st.content_margin_left = 10.0; btn_st.content_margin_top = 6.0
		btn_st.content_margin_right = 12.0; btn_st.content_margin_bottom = 6.0
		btn_st.bg_color = Color(0.08, 0.09, 0.11, 0.78)
		btn_st.border_width_left = 1; btn_st.border_width_top = 1
		btn_st.border_width_right = 1; btn_st.border_width_bottom = 1
		btn_st.border_color = Color(0.78, 0.81, 0.85, 0.25)
		btn_st.corner_radius_top_left = 8; btn_st.corner_radius_top_right = 8
		btn_st.corner_radius_bottom_left = 8; btn_st.corner_radius_bottom_right = 8
		btn_st.shadow_color = Color(0, 0, 0, 0.35)
		btn_st.shadow_size = 5
		btn_st.shadow_offset = Vector2(0, 2)
		var btn_st_h = btn_st.duplicate() as StyleBoxFlat
		btn_st_h.bg_color = Color(0.14, 0.16, 0.19, 0.90)
		btn_st_h.border_color = Color(0.85, 0.88, 0.92, 0.42)
		ver_btn.add_theme_stylebox_override("normal", btn_st)
		ver_btn.add_theme_stylebox_override("hover", btn_st_h)
		ver_btn.add_theme_stylebox_override("pressed", btn_st)
		ver_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		ver_btn.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
		ver_btn.add_theme_font_size_override("font_size", 22)
		for conn in ver_btn.pressed.get_connections():
			ver_btn.pressed.disconnect(conn["callable"])
		ver_btn.pressed.connect(func(): toggle_phone_orientation(true))

	if landscape_view:
		var land_st = StyleBoxFlat.new()
		land_st.bg_color = Color(0.06, 0.07, 0.09, 0.96)
		land_st.corner_radius_top_left = 16; land_st.corner_radius_top_right = 16
		land_st.corner_radius_bottom_left = 16; land_st.corner_radius_bottom_right = 16
		land_st.border_width_left = 1; land_st.border_width_top = 1
		land_st.border_width_right = 1; land_st.border_width_bottom = 1
		land_st.border_color = Color(0.78, 0.81, 0.85, 0.20)
		landscape_view.add_theme_stylebox_override("panel", land_st)

	if land_title:
		land_title.add_theme_font_size_override("font_size", 22)
		land_title.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))

	if cerrar_btn:
		var cls_st = StyleBoxFlat.new()
		cls_st.content_margin_left = 10.0; cls_st.content_margin_top = 6.0
		cls_st.content_margin_right = 12.0; cls_st.content_margin_bottom = 6.0
		cls_st.bg_color = Color(0.24, 0.11, 0.11, 0.94)
		cls_st.border_width_left = 1; cls_st.border_width_top = 1
		cls_st.border_width_right = 1; cls_st.border_width_bottom = 2
		cls_st.border_color = Color(0.78, 0.28, 0.26, 0.92)
		cls_st.corner_radius_top_left = 8; cls_st.corner_radius_top_right = 8
		cls_st.corner_radius_bottom_left = 8; cls_st.corner_radius_bottom_right = 8
		cerrar_btn.add_theme_stylebox_override("normal", cls_st)
		cerrar_btn.add_theme_stylebox_override("hover", cls_st)
		cerrar_btn.add_theme_stylebox_override("pressed", cls_st)
		cerrar_btn.add_theme_color_override("font_color", Color.WHITE)
		cerrar_btn.add_theme_font_size_override("font_size", 16)
		for conn in cerrar_btn.pressed.get_connections():
			cerrar_btn.pressed.disconnect(conn["callable"])
		cerrar_btn.pressed.connect(func(): toggle_phone_orientation(false))

	if col1_title:
		col1_title.add_theme_font_size_override("font_size", 16)
		col1_title.add_theme_color_override("font_color", C_AMBER)

	var row_st = StyleBoxFlat.new()
	row_st.bg_color = Color(0.08, 0.09, 0.12, 0.78)
	row_st.corner_radius_top_left = 8; row_st.corner_radius_top_right = 8
	row_st.corner_radius_bottom_left = 8; row_st.corner_radius_bottom_right = 8
	row_st.border_width_left = 1; row_st.border_width_top = 1
	row_st.border_width_right = 1; row_st.border_width_bottom = 1
	row_st.border_color = Color(0.78, 0.81, 0.85, 0.18)

	var lic_code_st = StyleBoxFlat.new()
	lic_code_st.bg_color = Color(0.11, 0.12, 0.14, 0.92)
	lic_code_st.border_width_left = 1; lic_code_st.border_width_top = 1
	lic_code_st.border_width_right = 1; lic_code_st.border_width_bottom = 1
	lic_code_st.border_color = Color(0.88, 0.68, 0.28, 0.70)
	lic_code_st.corner_radius_top_left = 6; lic_code_st.corner_radius_top_right = 6
	lic_code_st.corner_radius_bottom_left = 6; lic_code_st.corner_radius_bottom_right = 6

	if col1:
		for row_name in ["LicRow1", "LicRow2", "LicRow3"]:
			var r = col1.get_node_or_null(row_name) as Panel
			if r:
				r.add_theme_stylebox_override("panel", row_st)
				var r_code = r.get_node_or_null("HBox/Code") as Label
				if r_code:
					r_code.add_theme_stylebox_override("normal", lic_code_st)
					r_code.add_theme_font_size_override("font_size", 16)
					r_code.add_theme_color_override("font_color", Color.WHITE)
				var r_name = r.get_node_or_null("HBox/Name") as Label
				if r_name:
					r_name.add_theme_font_size_override("font_size", 15)
					r_name.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94))
				var r_status = r.get_node_or_null("HBox/Status") as Label
				if r_status:
					r_status.add_theme_font_size_override("font_size", 14)
					r_status.add_theme_color_override("font_color", C_GREEN)

	if col2_title:
		col2_title.add_theme_font_size_override("font_size", 16)
		col2_title.add_theme_color_override("font_color", C_AMBER)

	var pb_bg = StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.14, 0.15, 0.17, 0.88)
	pb_bg.corner_radius_top_left = 3; pb_bg.corner_radius_top_right = 3
	pb_bg.corner_radius_bottom_left = 3; pb_bg.corner_radius_bottom_right = 3
	var pb_fg = StyleBoxFlat.new()
	pb_fg.bg_color = Color(0.88, 0.68, 0.28, 0.92)
	pb_fg.corner_radius_top_left = 3; pb_fg.corner_radius_top_right = 3
	pb_fg.corner_radius_bottom_left = 3; pb_fg.corner_radius_bottom_right = 3

	if col2:
		for job_name in ["Job1", "Job2", "Job3"]:
			var j = col2.get_node_or_null(job_name) as VBoxContainer
			if j:
				var j_title = j.get_node_or_null("HBox/Title") as Label
				if j_title:
					j_title.add_theme_font_size_override("font_size", 14)
					j_title.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94))
				var j_pct = j.get_node_or_null("HBox/Pct") as Label
				if j_pct:
					j_pct.add_theme_font_size_override("font_size", 14)
					j_pct.add_theme_color_override("font_color", C_AMBER)
				var j_pbar = j.get_node_or_null("PBar") as ProgressBar
				if j_pbar:
					j_pbar.add_theme_stylebox_override("background", pb_bg)
					j_pbar.add_theme_stylebox_override("fill", pb_fg)

func toggle_phone_orientation(horizontal: bool) -> void:
	if not is_instance_valid(phone_frame) or not app_container_jobs:
		return
	if is_rotating or is_horizontal == horizontal:
		return
	is_rotating = true
	is_horizontal = horizontal
	
	var port_view = app_container_jobs.get_node_or_null("PortraitView") as Control
	var land_view = app_container_jobs.get_node_or_null("LandscapeView") as Control
	
	if is_horizontal:
		original_phone_position = phone_frame.position
		original_phone_scale = phone_frame.scale
		
		phone_frame.pivot_offset = Vector2(520, 860) / 2
		
		var viewport_size = get_viewport().get_visible_rect().size
		var target_pos = viewport_size / 2
		
		var target_scale_factor = (viewport_size.y * 0.85) / 520.0
		target_scale_factor = clamp(target_scale_factor, 1.0, 1.6)
		var target_scale = Vector2(target_scale_factor, target_scale_factor)
		
		var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(phone_frame, "rotation", deg_to_rad(90.0), 0.5)
		tw.tween_property(phone_frame, "scale", target_scale, 0.5)
		
		var target_position = target_pos - (Vector2(520, 860) / 2)
		tw.tween_property(phone_frame, "position", target_position, 0.5)
		
		if land_view:
			land_view.set_anchors_preset(Control.PRESET_TOP_LEFT)
			land_view.custom_minimum_size = Vector2(816, 504)
			land_view.size = Vector2(816, 504)
			land_view.pivot_offset = Vector2(816, 504) / 2
			land_view.position = Vector2(252 - 408, 408 - 252)
			land_view.rotation = deg_to_rad(-90.0)
		
		if port_view: port_view.visible = false
		if land_view: land_view.visible = true
		
		if open_button:
			open_button.visible = true
			
		tw.chain().tween_callback(func():
			is_rotating = false
		)
	else:
		var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(phone_frame, "rotation", 0.0, 0.5)
		tw.tween_property(phone_frame, "scale", Vector2.ONE, 0.5)
		
		var size_y = get_viewport().get_visible_rect().size.y
		var target_pos = Vector2(get_viewport().get_visible_rect().size.x - 520 - 25, size_y - 860 - 30)
		tw.tween_property(phone_frame, "position", target_pos, 0.5)
		
		if land_view:
			land_view.rotation = 0.0
			land_view.set_anchors_preset(Control.PRESET_FULL_RECT)
			land_view.position = Vector2.ZERO
			land_view.custom_minimum_size = Vector2.ZERO
		
		if port_view: port_view.visible = true
		if land_view: land_view.visible = false
		
		if open_button:
			open_button.visible = true
			
		tw.chain().tween_callback(func():
			is_rotating = false
			var size_y_now = get_viewport().get_visible_rect().size.y
			target_y_offset = size_y_now - 860 - 30
			current_y_offset = target_y_offset
		)

func notificar(mensaje: String, tipo: String = "info") -> void:
	# Crear una notificación flotante premium en la pantalla
	var notif_panel = PanelContainer.new()
	var notif_label = Label.new()
	
	# Configurar el texto
	notif_label.text = mensaje
	notif_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notif_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notif_label.custom_minimum_size = Vector2(400, 60)
	
	# Usar fuente Moderniz si está cargada
	if _font:
		notif_label.add_theme_font_override("font", _font)
	notif_label.add_theme_font_size_override("font_size", 20)
	
	# Colores basados en tipo
	var bg_col = Color(0.04, 0.06, 0.12, 0.9)
	var border_col = Color(0.20, 0.60, 1.00, 0.9) # Azul Waze
	if tipo == "exito":
		border_col = Color(0.14, 0.85, 0.45, 0.9) # Verde éxito
	elif tipo == "alerta":
		border_col = Color(0.95, 0.22, 0.22, 0.9) # Rojo alerta
		
	# Estilo Glassmorphism premium
	var style = StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = border_col
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 15
	style.content_margin_right = 15
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	
	notif_panel.add_theme_stylebox_override("panel", style)
	notif_panel.add_child(notif_label)
	add_child(notif_panel)
	
	# Posicionamiento: centrado horizontalmente en la parte superior del viewport
	notif_panel.anchors_preset = Control.PRESET_CENTER_TOP
	notif_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	
	var viewport_size = get_viewport().get_visible_rect().size
	notif_panel.position = Vector2((viewport_size.x - notif_panel.size.x) / 2.0, -100) # Inicia arriba fuera de la pantalla
	
	# Animar entrada (fade in + slide down)
	var tween = create_tween().set_parallel(true)
	notif_panel.modulate.a = 0.0
	var target_y = 50.0
	# Si el celular está abierto, posicionar para no tapar la cámara del celular
	if is_open:
		target_y = 80.0
		
	tween.tween_property(notif_panel, "modulate:a", 1.0, 0.3)
	tween.tween_property(notif_panel, "position:y", target_y, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# Esperar duración
	await get_tree().create_timer(3.0).timeout
	
	# Animar salida (fade out + slide up)
	var tween_out = create_tween().set_parallel(true)
	tween_out.tween_property(notif_panel, "modulate:a", 0.0, 0.3)
	tween_out.tween_property(notif_panel, "position:y", -100.0, 0.3)
	await tween_out.finished
	notif_panel.queue_free()

		


func _ejecutar_servicio_grua_tableta() -> void:
	var vehiculo_a_rescatar: Node3D = null
	var remolque_acoplado: RigidBody3D = null

	if has_node("/root/InputVehiculo"):
		var iv = get_node("/root/InputVehiculo")
		if "vehiculo_actual" in iv and is_instance_valid(iv.vehiculo_actual):
			vehiculo_a_rescatar = iv.vehiculo_actual as Node3D

	if not vehiculo_a_rescatar:
		var t800 = get_tree().current_scene.find_child("T800_A", true, false) as Node3D if get_tree() and get_tree().current_scene else null
		if not t800 and get_tree() and get_tree().current_scene:
			t800 = get_tree().current_scene.find_child("T800_Alargada", true, false) as Node3D
		vehiculo_a_rescatar = t800

	if not vehiculo_a_rescatar:
		var pl = get_tree().get_first_node_in_group("jugador") as Node3D if get_tree() else null
		if not pl and get_tree() and get_tree().current_scene:
			pl = get_tree().current_scene.find_child("Jugador", true, false) as Node3D
		vehiculo_a_rescatar = pl

	if not vehiculo_a_rescatar:
		notificar("No se encontró ningún vehículo para remolcar.", "error")
		return

	var hitch = vehiculo_a_rescatar.find_child("Enganche", true, false)
	if hitch and "conectado" in hitch and hitch.conectado and hitch.get("enganche_remoto"):
		if hitch.has_method("_buscar_cuerpo"):
			remolque_acoplado = hitch.call("_buscar_cuerpo", hitch.enganche_remoto) as RigidBody3D

	var puntos_rescate: Array[Vector3] = [
		Vector3(-42.41, 0.65, 132.81),
		Vector3(-140.30, 5.45, 478.24),
		Vector3(408.04, 2.05, 761.47),
	]
	var pos_actual = vehiculo_a_rescatar.global_position
	var punto_destino = puntos_rescate[0]
	var menor_distancia = 999999.0
	for pt in puntos_rescate:
		var d = pos_actual.distance_to(pt)
		if d < menor_distancia:
			menor_distancia = d
			punto_destino = pt

	var costo = 85000.0
	var datos = get_node_or_null("/root/DatosUsuario")
	if datos:
		datos.dinero -= costo
		if datos.has_method("save_local"):
			datos.save_local()
	registrar_movimiento_nequi("out", "Auxilio Vial / Grúa Mecánica", costo)

	if vehiculo_a_rescatar is RigidBody3D:
		var rb = vehiculo_a_rescatar as RigidBody3D
		rb.freeze = true
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.global_position = punto_destino + Vector3(0, 0.25, 0)
		rb.rotation = Vector3.ZERO
	else:
		vehiculo_a_rescatar.global_position = punto_destino + Vector3(0, 0.25, 0)
		vehiculo_a_rescatar.rotation.y = 0.0

	if is_instance_valid(remolque_acoplado):
		remolque_acoplado.freeze = true
		remolque_acoplado.linear_velocity = Vector3.ZERO
		remolque_acoplado.angular_velocity = Vector3.ZERO
		remolque_acoplado.rotation = Vector3.ZERO
		remolque_acoplado.global_position = punto_destino + Vector3(0, 0.25, 7.5)

	var tree = get_tree()
	if tree:
		tree.create_timer(0.35, true).timeout.connect(func():
			if is_instance_valid(vehiculo_a_rescatar) and vehiculo_a_rescatar is RigidBody3D:
				(vehiculo_a_rescatar as RigidBody3D).freeze = false
				(vehiculo_a_rescatar as RigidBody3D).linear_velocity = Vector3.ZERO
			if is_instance_valid(remolque_acoplado):
				remolque_acoplado.freeze = false
				remolque_acoplado.linear_velocity = Vector3.ZERO
		, CONNECT_ONE_SHOT)

	notificar("¡Asistencia completada! Vehículo enderezado (-$ 85.000)", "exito")
	close_phone()

# ═════════════════════════════════════════════════════════════════════════════
# PANEL MODAL: ASISTENCIA MECÁNICA EN CARRETERA 24/7 (GLASSMORPHIC COCKPIT)
# ═════════════════════════════════════════════════════════════════════════════
func _abrir_panel_asistencia_mecanica() -> void:
	if not is_instance_valid(phone_frame):
		return

	# Eliminar modal anterior si existiera
	var anterior = phone_frame.get_node_or_null("ModalAsistenciaMecanica")
	if is_instance_valid(anterior):
		anterior.queue_free()

	var modal = PanelContainer.new()
	modal.name = "ModalAsistenciaMecanica"
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP

	# Fondo Glassmorphic Cockpit
	var st_bg = StyleBoxFlat.new()
	st_bg.bg_color = Color(0.06, 0.07, 0.08, 0.96)
	st_bg.border_width_left = 2; st_bg.border_width_top = 2
	st_bg.border_width_right = 2; st_bg.border_width_bottom = 2
	st_bg.border_color = Color(0.88, 0.68, 0.28, 0.75) # Instrument Amber
	st_bg.corner_radius_top_left = 12; st_bg.corner_radius_top_right = 12
	st_bg.corner_radius_bottom_left = 12; st_bg.corner_radius_bottom_right = 12
	st_bg.shadow_color = Color(0, 0, 0, 0.8)
	st_bg.shadow_size = 18
	modal.add_theme_stylebox_override("panel", st_bg)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	modal.add_child(margin)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_vbox)

	# Encabezado
	var header_hbox = HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header_hbox)

	var title_lbl = Label.new()
	title_lbl.text = "🛠️ AUXILIO MECÁNICO 24/7"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28, 1.0))
	header_hbox.add_child(title_lbl)

	var close_btn = Button.new()
	close_btn.text = "✕ CERRAR"
	close_btn.custom_minimum_size = Vector2(120, 42)
	var st_close = StyleBoxFlat.new()
	st_close.bg_color = Color(0.78, 0.28, 0.26, 0.90)
	st_close.corner_radius_top_left = 8; st_close.corner_radius_top_right = 8
	st_close.corner_radius_bottom_left = 8; st_close.corner_radius_bottom_right = 8
	close_btn.add_theme_stylebox_override("normal", st_close)
	close_btn.add_theme_font_size_override("font_size", 17)
	close_btn.pressed.connect(func():
		var tw_close = modal.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_close.tween_property(modal, "modulate:a", 0.0, 0.18)
		tw_close.parallel().tween_property(modal, "scale", Vector2(0.94, 0.94), 0.18)
		tw_close.tween_callback(modal.queue_free)
	)
	header_hbox.add_child(close_btn)

	var sub_lbl = Label.new()
	sub_lbl.text = "Despacho satelital de vehículo de auxilio con mecánico a tu ubicación actual en carretera."
	sub_lbl.add_theme_font_size_override("font_size", 18)
	sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82, 0.90))
	root_vbox.add_child(sub_lbl)

	var sep = HSeparator.new()
	root_vbox.add_child(sep)

	# Scroll y Lista de Tarjetas
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	var cards_vbox = VBoxContainer.new()
	cards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_vbox.add_theme_constant_override("separation", 12)
	scroll.add_child(cards_vbox)

	var opciones = [
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.COMBUSTIBLE,
			"icono": "⛽",
			"titulo": "Suministro de Combustible Diésel / Gasolina",
			"desc": "El mecánico arriba con un bidón y suministra 140 L directo al tanque si te quedaste varado.",
			"tarifa": 60000,
			"color": Color(1.0, 0.65, 0.15)
		},
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.PINCHAZO,
			"icono": "🛞",
			"titulo": "Cambio de Llanta Ponchada / Pinchazo",
			"desc": "El mecánico usa gato hidráulico y llave neumática para montar y calibrar un neumático a 110 PSI.",
			"tarifa": 85000,
			"color": Color(0.25, 0.75, 1.0)
		},
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.AVERIA_MECANICA,
			"icono": "🔧",
			"titulo": "Reparación de Avería Mecánica / Motor",
			"desc": "Diagnóstico de inyección, circuitos y temperatura para dejar el camión operativo.",
			"tarifa": 120000,
			"color": Color(1.0, 0.80, 0.20)
		},
		{
			"tipo": ServicioMecanicoCarretera.TipoServicio.DESVOLCAR_RESCATE,
			"icono": "🏗️",
			"titulo": "Rescate y Desvolcado con Winche",
			"desc": "Maniobra pesada de estabilización y tracción con winche hidráulico si te volcaste o saliste de la vía.",
			"tarifa": 150000,
			"color": Color(0.92, 0.35, 0.35)
		}
	]

	for opc in opciones:
		var card = _crear_tarjeta_servicio_mecanico(opc, modal)
		cards_vbox.add_child(card)

	phone_frame.add_child(modal)

	# Transición suave (fade + scale)
	modal.pivot_offset = phone_frame.size / 2.0
	modal.scale = Vector2(0.92, 0.92)
	modal.modulate.a = 0.0
	var tw_in = modal.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw_in.tween_property(modal, "scale", Vector2(1.0, 1.0), 0.28)
	tw_in.parallel().tween_property(modal, "modulate:a", 1.0, 0.24)

func _crear_tarjeta_servicio_mecanico(data: Dictionary, modal: Control) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 95)
	
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.10, 0.13, 0.92)
	st.border_width_left = 3; st.border_width_top = 1
	st.border_width_right = 1; st.border_width_bottom = 2
	st.border_color = data["color"]
	st.corner_radius_top_left = 8; st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8; st.corner_radius_bottom_right = 8
	st.shadow_color = Color(0, 0, 0, 0.4)
	st.shadow_size = 6
	panel.add_theme_stylebox_override("panel", st)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	margin.add_child(hbox)

	var icon_lbl = Label.new()
	icon_lbl.text = data["icono"]
	icon_lbl.add_theme_font_size_override("font_size", 38)
	hbox.add_child(icon_lbl)

	var text_vbox = VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(text_vbox)

	var title_lbl = Label.new()
	title_lbl.text = data["titulo"]
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color(0.96, 0.96, 0.98))
	text_vbox.add_child(title_lbl)

	var desc_lbl = Label.new()
	desc_lbl.text = data["desc"]
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.add_theme_color_override("font_color", Color(0.72, 0.75, 0.80))
	text_vbox.add_child(desc_lbl)

	# Botón de llamada con precio
	var btn_call = Button.new()
	btn_call.text = "LLAMAR\n$ %s" % _formatear_pesos_colombianos(data["tarifa"])
	btn_call.custom_minimum_size = Vector2(150, 60)
	btn_call.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	var st_btn = StyleBoxFlat.new()
	st_btn.bg_color = Color(0.10, 0.12, 0.16, 0.90)
	st_btn.border_width_left = 1; st_btn.border_width_top = 1
	st_btn.border_width_right = 1; st_btn.border_width_bottom = 2
	st_btn.border_color = Color(0.88, 0.68, 0.28, 0.85) # Amber border
	st_btn.corner_radius_top_left = 8; st_btn.corner_radius_top_right = 8
	st_btn.corner_radius_bottom_left = 8; st_btn.corner_radius_bottom_right = 8
	st_btn.shadow_color = Color(0.88, 0.68, 0.28, 0.2)
	st_btn.shadow_size = 4
	btn_call.add_theme_stylebox_override("normal", st_btn)
	
	var st_btn_hover = st_btn.duplicate() as StyleBoxFlat
	st_btn_hover.bg_color = Color(0.88, 0.68, 0.28, 0.85)
	btn_call.add_theme_stylebox_override("hover", st_btn_hover)
	btn_call.add_theme_font_size_override("font_size", 17)
	btn_call.add_theme_color_override("font_color", Color.WHITE)

	btn_call.pressed.connect(func():
		modal.queue_free()
		close_phone()
		ServicioMecanicoCarretera.solicitar_servicio(data["tipo"])
	)
	hbox.add_child(btn_call)
	return panel

# ═════════════════════════════════════════════════════════════════════════════
#  ACCIONES RÁPIDAS: VOLVER AL SPAWN, SACAR TRAILER Y PERSONALIZACIÓN ONLINE
# ═════════════════════════════════════════════════════════════════════════════

func _obtener_vehiculo_local_tableta() -> Node3D:
	var jug := _obtener_jugador_local_tableta()
	if jug and "_vehiculo_actual" in jug:
		var v_jug = jug.get("_vehiculo_actual")
		if is_instance_valid(v_jug) and v_jug is Node3D:
			return v_jug as Node3D
	var gv := get_node_or_null("/root/GestorVehiculos")
	if gv and "vehiculo_actual" in gv and is_instance_valid(gv.vehiculo_actual):
		return gv.vehiculo_actual as Node3D
	if has_node("/root/InputVehiculo"):
		var iv = get_node("/root/InputVehiculo")
		if "vehiculo_actual" in iv and is_instance_valid(iv.vehiculo_actual):
			return iv.vehiculo_actual as Node3D
	var cs := get_tree().current_scene if get_tree() else null
	if not cs:
		return null
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		var v_mp := cs.find_child("Vehiculo_" + str(multiplayer.get_unique_id()), true, false) as Node3D
		if v_mp:
			return v_mp
	for nm in ["T800_A", "T800_A_Prueba", "T800_Alargada"]:
		var found := cs.find_child(nm, true, false) as Node3D
		if found:
			return found
	var grupo := get_tree().get_nodes_in_group("vehiculo_jugador")
	if not grupo.is_empty() and grupo[0] is Node3D:
		return grupo[0] as Node3D
	return null

func _obtener_jugador_local_tableta() -> Node3D:
	if is_instance_valid(player):
		return player
	var cs := get_tree().current_scene if get_tree() else null
	if cs and is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
		var j_mp := cs.find_child("Jugador_" + str(multiplayer.get_unique_id()), true, false) as Node3D
		if j_mp:
			return j_mp
	var pl := get_tree().get_first_node_in_group("jugador") as Node3D if get_tree() else null
	if not pl and cs:
		pl = cs.find_child("Jugador", true, false) as Node3D
	return pl

func _calcular_altura_suelo_spawn(cs: Node, pos: Vector3, excluir: Array[RID] = []) -> float:
	var mejor_y: float = pos.y
	var encontro := false
	if cs:
		var ctrl_terr := cs.find_child("ControladorTerreno", true, false)
		if ctrl_terr and "terrain" in ctrl_terr and is_instance_valid(ctrl_terr.terrain) and ctrl_terr.terrain.data:
			var h_t: float = ctrl_terr.terrain.data.get_height(pos)
			if not is_nan(h_t) and not is_inf(h_t):
				mejor_y = h_t
				encontro = true
		if cs is Node3D and (cs as Node3D).get_world_3d():
			var space := (cs as Node3D).get_world_3d().direct_space_state
			if space:
				var q := PhysicsRayQueryParameters3D.create(
					Vector3(pos.x, pos.y + 2.5, pos.z),
					Vector3(pos.x, pos.y - 12.0, pos.z),
					1,
					excluir
				)
				var res := space.intersect_ray(q)
				if not res.is_empty():
					var ray_y: float = (res["position"] as Vector3).y
					if not encontro or ray_y > mejor_y:
						mejor_y = ray_y
						encontro = true
	return mejor_y

func _teletransportar_cuerpo_spawn(cuerpo: Node3D, xf_destino: Transform3D, tp_token: int) -> void:
	if not is_instance_valid(cuerpo):
		return
	var dest_pos := xf_destino.origin
	cuerpo.set_meta("_teletransportando_spawn", true)
	cuerpo.set_meta("_spawn_tp_token", tp_token)
	cuerpo.set_meta("_pos_segura_mapa", dest_pos)
	if "_pos_segura_mapa" in cuerpo:
		cuerpo.set("_pos_segura_mapa", dest_pos)
	if "_pos_objetivo" in cuerpo:
		cuerpo.set("_pos_objetivo", dest_pos)
	if cuerpo is RigidBody3D:
		var rb := cuerpo as RigidBody3D
		rb.freeze = true
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.global_transform = xf_destino
		var rid := rb.get_rid()
		if rid.is_valid():
			PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM, xf_destino)
			PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
			PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
	else:
		cuerpo.global_transform = xf_destino

func _volver_al_spawn_rapido() -> void:
	var cs := get_tree().current_scene if get_tree() else null
	var spawn_pos := Vector3(30.4923, 1.0, 786.3555)
	var veh_xf := Transform3D(Basis.IDENTITY, spawn_pos + Vector3(3.6, 0.45, -2.5))
	var encontro_en_escena := false
	var es_multi: bool = is_inside_tree() and multiplayer != null and multiplayer.has_multiplayer_peer()

	var slot_idx := 0
	if es_multi:
		var pm := get_node_or_null("/root/PlayersManager")
		if pm and pm.has_method("obtener_slot"):
			slot_idx = clampi(int(pm.call("obtener_slot", multiplayer.get_unique_id())), 0, 4)

	if cs:
		var marker_p := cs.get_node_or_null("PuntosSpawn/PuntosJugadores/SpawnJugador" + str(slot_idx + 1)) as Node3D
		if not marker_p:
			marker_p = cs.get_node_or_null("PuntosSpawn/PuntosJugadores/SpawnJugador1") as Node3D
		var marker_v := cs.get_node_or_null("PuntosSpawn/PuntosVehiculos/SpawnVehiculo" + str(slot_idx + 1)) as Node3D
		if not marker_v:
			marker_v = cs.get_node_or_null("PuntosSpawn/PuntosVehiculos/SpawnVehiculo1") as Node3D
		if marker_p:
			spawn_pos = marker_p.global_position
			if marker_v:
				veh_xf = Transform3D(marker_v.global_transform.basis.orthonormalized(), marker_v.global_position)
			else:
				veh_xf = Transform3D(Basis.IDENTITY, spawn_pos + Vector3(3.6, 0.45, -2.5))
			encontro_en_escena = true
		else:
			var ctrl_sp := cs.find_child("ControladorSpawn", true, false)
			if ctrl_sp and ctrl_sp.has_method("obtener_transform_spawn"):
				var xf: Transform3D = ctrl_sp.call("obtener_transform_spawn")
				var basis_sp := xf.basis.orthonormalized()
				var right := basis_sp.x.normalized()
				var fwd := -basis_sp.z.normalized()
				var offsets_x := [0.0, 8.0, -8.0, 16.0, -16.0]
				var off_x: float = offsets_x[slot_idx] if es_multi else 0.0
				var base_origin := xf.origin + right * off_x
				veh_xf = Transform3D(basis_sp, base_origin)
				spawn_pos = base_origin - right * 2.6 - fwd * 2.2
				encontro_en_escena = true

	if not encontro_en_escena and Engine.has_meta("nt_mp_spawn_pos"):
		var sp_meta: Variant = Engine.get_meta("nt_mp_spawn_pos")
		if sp_meta is Vector3:
			var offsets_x := [0.0, 8.0, -8.0, 16.0, -16.0]
			var off_x: float = offsets_x[slot_idx] if es_multi else 0.0
			var base_meta := (sp_meta as Vector3) + Vector3(off_x, 0.0, 0.0)
			veh_xf = Transform3D(Basis.IDENTITY, base_meta)
			spawn_pos = base_meta + Vector3(-2.6, 0.0, 2.2)

	var veh := _obtener_vehiculo_local_tableta()
	var jug := _obtener_jugador_local_tableta()
	var remolque: RigidBody3D = null
	var excluir_rids: Array[RID] = []
	if veh is CollisionObject3D:
		excluir_rids.append((veh as CollisionObject3D).get_rid())
	if jug is CollisionObject3D:
		excluir_rids.append((jug as CollisionObject3D).get_rid())

	if veh:
		var hitch := veh.find_child("Enganche", true, false)
		if hitch and "conectado" in hitch and hitch.conectado and hitch.get("enganche_remoto"):
			if hitch.has_method("_buscar_cuerpo"):
				remolque = hitch.call("_buscar_cuerpo", hitch.enganche_remoto) as RigidBody3D
				if is_instance_valid(remolque):
					excluir_rids.append(remolque.get_rid())

	spawn_pos.y = _calcular_altura_suelo_spawn(cs, spawn_pos, excluir_rids) + 0.35
	veh_xf.origin.y = _calcular_altura_suelo_spawn(cs, veh_xf.origin, excluir_rids) + 0.45

	if cs:
		var ctrl_terr := cs.find_child("ControladorTerreno", true, false)
		if ctrl_terr and "terrain" in ctrl_terr and is_instance_valid(ctrl_terr.terrain):
			var objetivo_terr: Node3D = veh if is_instance_valid(veh) else jug
			if is_instance_valid(objetivo_terr):
				ctrl_terr.terrain.set("collision_target", objetivo_terr)

	var tp_token := Time.get_ticks_msec()
	if veh:
		_teletransportar_cuerpo_spawn(veh, veh_xf, tp_token)

	if is_instance_valid(remolque):
		var atras := veh_xf.basis.z.normalized()
		var rem_pos := veh_xf.origin + atras * 9.5
		rem_pos.y = _calcular_altura_suelo_spawn(cs, rem_pos, excluir_rids) + 0.45
		_teletransportar_cuerpo_spawn(remolque, Transform3D(veh_xf.basis, rem_pos), tp_token)

	if jug:
		var conduciendo: bool = (jug.get("_conduciendo") == true)
		var dest_jug: Vector3 = veh_xf.origin + Vector3(0.0, 1.2, 0.0) if (conduciendo and veh) else spawn_pos
		if jug is CharacterBody3D:
			(jug as CharacterBody3D).velocity = Vector3.ZERO
		if "_vel_horizontal" in jug:
			jug.set("_vel_horizontal", Vector3.ZERO)
		if "_ultima_pos_segura" in jug:
			jug.set("_ultima_pos_segura", dest_jug)
		if "_tiene_pos_segura" in jug:
			jug.set("_tiene_pos_segura", not conduciendo)
		if "_spawn_estabilizar_timer" in jug:
			jug.set("_spawn_estabilizar_timer", 0.85)
		if "_pos_objetivo" in jug:
			jug.set("_pos_objetivo", dest_jug)
		jug.global_position = dest_jug

	if get_tree():
		get_tree().create_timer(0.65, true).timeout.connect(func():
			for cuerpo in [veh, remolque]:
				if is_instance_valid(cuerpo):
					if int(cuerpo.get_meta("_spawn_tp_token", 0)) != tp_token:
						continue
					cuerpo.remove_meta("_teletransportando_spawn")
					cuerpo.remove_meta("_spawn_tp_token")
					cuerpo.set_meta("_pos_segura_mapa", cuerpo.global_position)
					if "_pos_segura_mapa" in cuerpo:
						cuerpo.set("_pos_segura_mapa", cuerpo.global_position)
					if cuerpo is RigidBody3D:
						var rb := cuerpo as RigidBody3D
						rb.linear_velocity = Vector3.ZERO
						rb.angular_velocity = Vector3.ZERO
						rb.sleeping = false
						var rid := rb.get_rid()
						if rid.is_valid():
							PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
							PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
						rb.freeze = false
		, CONNECT_ONE_SHOT)

	notificar("¡Has vuelto al punto de Spawn!", "exito")
	close_phone()

func _sacar_trailer_rapido() -> void:
	var cs := get_tree().current_scene if get_tree() else null
	if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer() and cs:
		var mm := cs.find_child("MultiplayerManager", true, false)
		if mm and mm.has_method("solicitar_spawn_trailer"):
			mm.solicitar_spawn_trailer.rpc_id(1, multiplayer.get_unique_id(), TrailerFactory.RUTA_CHASIS_DEFECTO)
			notificar("¡Trailer generado detrás de tu vehículo (Online)!", "exito")
			close_phone()
			return

	var veh := _obtener_vehiculo_local_tableta()
	if not veh or not cs:
		notificar("No se encontró tu vehículo para acoplar un trailer.", "error")
		return
	var previo := cs.find_child("Trailer_Local", true, false)
	if previo:
		previo.queue_free()
	var atras := veh.global_transform.basis.z.normalized()
	var pos := veh.global_position + atras * 9.5 + Vector3(0.0, 0.35, 0.0)
	var trailer := TrailerFactory.crear_trailer(TrailerFactory.RUTA_CHASIS_DEFECTO, "rin_t2_cromo", pos, Vector3(0.0, veh.rotation.y, 0.0))
	if not trailer:
		notificar("No se pudo instanciar el trailer.", "error")
		return
	trailer.name = "Trailer_Local"
	cs.add_child(trailer)
	notificar("¡Trailer generado detrás de tu vehículo!", "exito")
	close_phone()

func _abrir_modal_personalizacion_rapida() -> void:
	var veh := _obtener_vehiculo_local_tableta()
	if not veh:
		notificar("No se encontró tu vehículo para personalizar.", "error")
		return
	var comp := veh.find_child("CustomizerComponent", true, false) as CustomizerComponent
	if not comp:
		comp = CustomizerComponent.new()
		comp.name = "CustomizerComponent"
		veh.add_child(comp)
	if comp.materiales_detectados.is_empty():
		comp.detectar_materiales_personalizables()

	var overlay := ColorRect.new()
	overlay.name = "ModalPersonalizacionRapida"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.04, 0.72)
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.95)
	sb.border_width_left = 1; sb.border_width_top = 1
	sb.border_width_right = 1; sb.border_width_bottom = 1
	sb.border_color = Color(0.78, 0.81, 0.85, 0.25)
	sb.corner_radius_top_left = 12; sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12; sb.corner_radius_bottom_right = 12
	sb.shadow_color = Color(0, 0, 0, 0.65); sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", 24)
	mc.add_theme_constant_override("margin_right", 24)
	mc.add_theme_constant_override("margin_top", 22)
	mc.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(mc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	mc.add_child(vb)

	var lbl_t := Label.new()
	lbl_t.text = "PERSONALIZACIÓN RÁPIDA (CARROCERÍA Y NEÓN)"
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.add_theme_font_size_override("font_size", 22)
	lbl_t.add_theme_color_override("font_color", C_AMBER)
	vb.add_child(lbl_t)

	var estado := {
		"color": comp.color_actual,
		"metallic": comp.metallic_actual,
		"roughness": comp.roughness_actual,
		"neon_on": comp.neon_enabled_actual,
		"neon_color": comp.neon_color_actual,
		"neon_int": maxf(comp.neon_intensity_actual, 1.2)
	}

	var aplicar_y_sincronizar := func():
		comp.aplicar_pintura(estado["color"], estado["metallic"], estado["roughness"], 0.5)
		comp.aplicar_neon(estado["neon_on"], estado["neon_color"], estado["neon_int"])
		comp.guardar_personalizacion()
		var cs := get_tree().current_scene if get_tree() else null
		if is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer() and cs:
			var mm := cs.find_child("MultiplayerManager", true, false)
			if mm and mm.has_method("sincronizar_personalizacion_vehiculo"):
				mm.sincronizar_personalizacion_vehiculo.rpc(
					multiplayer.get_unique_id(),
					(estado["color"] as Color).to_html(),
					float(estado["metallic"]),
					float(estado["roughness"]),
					bool(estado["neon_on"]),
					(estado["neon_color"] as Color).to_html(),
					float(estado["neon_int"])
				)

	var lbl_p := Label.new()
	lbl_p.text = "Color de Carrocería:"
	lbl_p.add_theme_font_size_override("font_size", 18)
	lbl_p.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(lbl_p)

	var grid_p := GridContainer.new()
	grid_p.columns = 5
	grid_p.add_theme_constant_override("h_separation", 10)
	grid_p.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid_p)

	var paleta_pintura := [
		["Blanco", Color(0.95, 0.96, 0.98)],
		["Ámbar", Color(0.88, 0.68, 0.28)],
		["Rojo", Color(0.82, 0.14, 0.16)],
		["Azul", Color(0.12, 0.42, 0.88)],
		["Verde", Color(0.14, 0.72, 0.36)],
		["Negro", Color(0.08, 0.09, 0.11)],
		["Grafito", Color(0.28, 0.31, 0.36)],
		["Naranja", Color(0.95, 0.42, 0.08)],
		["Amarillo", Color(0.96, 0.82, 0.12)],
		["Violeta", Color(0.55, 0.20, 0.82)],
	]
	for item in paleta_pintura:
		var btn_c := Button.new()
		btn_c.text = item[0]
		btn_c.custom_minimum_size = Vector2(114, 44)
		btn_c.add_theme_font_size_override("font_size", 15)
		var st_c := StyleBoxFlat.new()
		st_c.bg_color = (item[1] as Color).darkened(0.15)
		st_c.border_width_left = 2; st_c.border_width_top = 2
		st_c.border_width_right = 2; st_c.border_width_bottom = 2
		st_c.border_color = Color(0.85, 0.88, 0.92, 0.45)
		st_c.corner_radius_top_left = 8; st_c.corner_radius_top_right = 8
		st_c.corner_radius_bottom_left = 8; st_c.corner_radius_bottom_right = 8
		btn_c.add_theme_stylebox_override("normal", st_c)
		var col_val: Color = item[1]
		btn_c.pressed.connect(func():
			estado["color"] = col_val
			aplicar_y_sincronizar.call()
		)
		grid_p.add_child(btn_c)

	var btn_metal := Button.new()
	btn_metal.text = "ACABADO: METÁLICO" if float(estado["metallic"]) >= 0.4 else "ACABADO: BRILLANTE"
	btn_metal.custom_minimum_size = Vector2(0, 44)
	btn_metal.add_theme_font_size_override("font_size", 16)
	btn_metal.pressed.connect(func():
		if float(estado["metallic"]) < 0.4:
			estado["metallic"] = 0.75
			estado["roughness"] = 0.22
			btn_metal.text = "ACABADO: METÁLICO"
		else:
			estado["metallic"] = 0.15
			estado["roughness"] = 0.32
			btn_metal.text = "ACABADO: BRILLANTE"
		aplicar_y_sincronizar.call()
	)
	vb.add_child(btn_metal)

	var lbl_n := Label.new()
	lbl_n.text = "Neones Inferiores:"
	lbl_n.add_theme_font_size_override("font_size", 18)
	lbl_n.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(lbl_n)

	var btn_neon_toggle := Button.new()
	btn_neon_toggle.text = "NEÓN: ENCENDIDO" if bool(estado["neon_on"]) else "NEÓN: APAGADO"
	btn_neon_toggle.custom_minimum_size = Vector2(0, 46)
	btn_neon_toggle.add_theme_font_size_override("font_size", 17)
	btn_neon_toggle.pressed.connect(func():
		estado["neon_on"] = not bool(estado["neon_on"])
		btn_neon_toggle.text = "NEÓN: ENCENDIDO" if bool(estado["neon_on"]) else "NEÓN: APAGADO"
		aplicar_y_sincronizar.call()
	)
	vb.add_child(btn_neon_toggle)

	var hb_neones := HBoxContainer.new()
	hb_neones.add_theme_constant_override("separation", 8)
	vb.add_child(hb_neones)
	for n_item in [
		["Azul", Color(0.10, 0.55, 1.0)],
		["Ámbar", Color(1.0, 0.65, 0.12)],
		["Verde", Color(0.15, 0.95, 0.45)],
		["Rojo", Color(0.95, 0.18, 0.22)],
		["Morado", Color(0.75, 0.20, 1.0)],
		["Blanco", Color(0.95, 0.98, 1.0)],
	]:
		var bn := Button.new()
		bn.text = n_item[0]
		bn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bn.custom_minimum_size = Vector2(0, 42)
		var ncol: Color = n_item[1]
		bn.pressed.connect(func():
			estado["neon_on"] = true
			estado["neon_color"] = ncol
			btn_neon_toggle.text = "NEÓN: ENCENDIDO"
			aplicar_y_sincronizar.call()
		)
		hb_neones.add_child(bn)

	var btn_cerrar := Button.new()
	btn_cerrar.text = "LISTO / CERRAR"
	btn_cerrar.custom_minimum_size = Vector2(0, 50)
	btn_cerrar.add_theme_font_size_override("font_size", 18)
	var st_ok := StyleBoxFlat.new()
	st_ok.bg_color = Color(0.12, 0.14, 0.18, 0.9)
	st_ok.border_width_left = 2; st_ok.border_width_top = 2
	st_ok.border_width_right = 2; st_ok.border_width_bottom = 2
	st_ok.border_color = C_AMBER
	st_ok.corner_radius_top_left = 10; st_ok.corner_radius_top_right = 10
	st_ok.corner_radius_bottom_left = 10; st_ok.corner_radius_bottom_right = 10
	btn_cerrar.add_theme_stylebox_override("normal", st_ok)
	btn_cerrar.pressed.connect(func(): overlay.queue_free())
	vb.add_child(btn_cerrar)

	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	panel.pivot_offset = Vector2(340, 230)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
