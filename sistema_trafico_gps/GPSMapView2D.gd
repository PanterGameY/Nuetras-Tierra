extends PanelContainer
class_name GPSMapView2D

## ══════════════════════════════════════════════════════════════════════════════
##  GPSMapView2D.gd
##  Mapa interactivo 2D con paneo/zoom táctil, jugadores remotos con nombre,
##  iconos POI (estacionamiento, mecánico, mensajería, carga/descarga, etc.)
##  y checkpoints animados de mensajero. Estilo Automotive Glassmorphism.
## ══════════════════════════════════════════════════════════════════════════════

signal route_requested(destination_3d: Vector3)
signal poi_selected(poi: Dictionary)

const FONT_MODERNIZ_PATH := "res://recursos/fonts/Moderniz.otf"
const FONT_CREATO_PATH := "res://recursos/fonts/CreatoDisplay-Medium.otf"
const MAP_SCALE_DEFAULT := 2.0
const MIN_ZOOM := 0.12
const MAX_ZOOM := 4.0

const RUTA_ICONOS := {
	"estacionamiento": "res://recursos/iconos_mapa/ico_estacionamiento.svg",
	"mecanico": "res://recursos/iconos_mapa/ico_mecanico.svg",
	"mensajeria": "res://recursos/iconos_mapa/ico_mensajeria.svg",
	"carga": "res://recursos/iconos_mapa/ico_carga.svg",
	"descarga": "res://recursos/iconos_mapa/ico_descarga.svg",
	"alquiler_trailer": "res://recursos/iconos_mapa/ico_alquiler_trailer.svg",
	"gasolinera": "res://recursos/iconos_mapa/ico_gasolinera.svg",
	"checkpoint": "res://recursos/iconos_mapa/ico_checkpoint.svg"
}

const COLORES_POI := {
	"estacionamiento": Color(0.32, 0.70, 1.00, 1.0),
	"mecanico": Color(0.95, 0.56, 0.24, 1.0),
	"mensajeria": Color(0.88, 0.68, 0.28, 1.0),
	"carga": Color(0.28, 0.86, 0.52, 1.0),
	"descarga": Color(0.92, 0.42, 0.36, 1.0),
	"alquiler_trailer": Color(0.68, 0.54, 0.96, 1.0),
	"gasolinera": Color(0.96, 0.80, 0.30, 1.0),
	"checkpoint": Color(0.98, 0.74, 0.22, 1.0)
}

@export var gps_manager: GPSManager2D = null
@export var modo_embebido: bool = false

var loaded_font: Font = null
var label_font: Font = null

var title_label: Label = null
var instruction_label: Label = null
var distance_label: Label = null
var map_viewport_container: Control = null
var btn_calculate_route: Button = null
var btn_center_map: Button = null
var btn_close: Button = null

var target_3d: Node3D = null
var player_pos_2d: Vector2 = Vector2.ZERO
var player_rotation_rad: float = 0.0
var destination_pos_2d: Vector2 = Vector2.ZERO
var has_active_destination: bool = false
var current_route_2d: PackedVector2Array = PackedVector2Array()

# Paneo y Zoom interactivo (camera_center_2d mantiene fija la vista aunque hagas zoom o te muevas)
var offset_paneo: Vector2 = Vector2.ZERO
var camera_center_2d: Vector2 = Vector2.ZERO
var zoom_factor: float = 0.75
var siguiendo_jugador: bool = true

# Alias de compatibilidad
var view_center_offset: Vector2:
	get: return offset_paneo
	set(v): offset_paneo = v
var zoom_level: float:
	get: return zoom_factor
	set(v): zoom_factor = clampf(v, MIN_ZOOM, MAX_ZOOM)

var _arrastrando: bool = false
var _press_start_pos: Vector2 = Vector2.ZERO
var _press_moved_dist: float = 0.0
var _anim_time: float = 0.0
var _poi_scan_timer: float = 0.0
var _road_scan_timer: float = 0.0
var _last_scene_ref: Node = null
var _tnm_connected: Node = null
var _last_road_count: int = -1

var _iconos_poi: Dictionary = {}
var _pois_cacheados: Array[Dictionary] = []
var _rutas_viales_cacheadas: Array[PackedVector2Array] = []
var _intersecciones_viales_2d: Array[PackedVector2Array] = []
var _zonas_agua_2d: Array[PackedVector2Array] = []
var _zonas_asfalto_2d: Array[PackedVector2Array] = []
var _edificios_2d: Array[Dictionary] = []
var _vegetacion_2d: Array[Dictionary] = []
var _geo_ciudad_escaneada: bool = false
var _es_movil: bool = false
var _sb_etiqueta_cache: StyleBoxFlat = null
var _sb_coord_cache: StyleBoxFlat = null
var _remote_players_cache: Array[Dictionary] = []
var _remote_scan_timer: float = 0.0
var _redraw_timer: float = 0.0
var _last_draw_pos: Vector2 = Vector2.INF
var _last_draw_rot: float = -999.0
var _last_draw_zoom: float = -1.0
var _last_draw_pan: Vector2 = Vector2.INF


func _ready() -> void:
	_es_movil = OS.has_feature("android") or OS.has_feature("ios")
	_sb_etiqueta_cache = StyleBoxFlat.new()
	_sb_etiqueta_cache.bg_color = Color(0.05, 0.06, 0.085, 0.90)
	_sb_etiqueta_cache.set_border_width_all(1)
	_sb_etiqueta_cache.set_corner_radius_all(7)
	_sb_etiqueta_cache.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	_sb_etiqueta_cache.shadow_size = 3 if _es_movil else 4

	_sb_coord_cache = StyleBoxFlat.new()
	_sb_coord_cache.bg_color = Color(0.05, 0.06, 0.08, 0.84)
	_sb_coord_cache.border_color = Color(0.78, 0.81, 0.85, 0.25)
	_sb_coord_cache.set_border_width_all(1)
	_sb_coord_cache.set_corner_radius_all(6)

	_load_custom_fonts()
	_cargar_iconos_poi()
	_apply_glassmorphic_style()
	_build_ui_layout()

	if gps_manager:
		if not gps_manager.gps_route_updated.is_connected(_on_route_updated):
			gps_manager.gps_route_updated.connect(_on_route_updated)
		if not gps_manager.vehicle_position_updated.is_connected(_on_vehicle_position_updated):
			gps_manager.vehicle_position_updated.connect(_on_vehicle_position_updated)
		if target_3d == null and is_instance_valid(gps_manager.tracked_target_3d):
			target_3d = gps_manager.tracked_target_3d

	_last_scene_ref = get_tree().current_scene if get_tree() else null
	_escanear_pois_mundo()
	_escanear_red_vial()
	_escanear_geometria_ciudad()
	_escanear_jugadores_remotos()

	if not modo_embebido:
		animate_open()


func configurar_objetivo(objetivo_3d: Node3D) -> void:
	target_3d = objetivo_3d
	_actualizar_posicion_local()


func set_zoom(nuevo_zoom: float) -> void:
	zoom_factor = clampf(nuevo_zoom, MIN_ZOOM, MAX_ZOOM)
	if map_viewport_container:
		map_viewport_container.queue_redraw()


func zoom_in() -> void:
	set_zoom(zoom_factor * 1.28)


func zoom_out() -> void:
	set_zoom(zoom_factor / 1.28)


func centrar_en_jugador() -> void:
	offset_paneo = Vector2.ZERO
	siguiendo_jugador = true
	_actualizar_posicion_local()
	camera_center_2d = player_pos_2d
	if map_viewport_container:
		map_viewport_container.queue_redraw()


func establecer_ruta_3d(ruta_3d: PackedVector3Array) -> void:
	current_route_2d.clear()
	for p in ruta_3d:
		current_route_2d.append(_world_to_map(p))
	if not current_route_2d.is_empty():
		destination_pos_2d = current_route_2d[-1]
		has_active_destination = true
	if map_viewport_container:
		map_viewport_container.queue_redraw()


func limpiar_ruta() -> void:
	current_route_2d.clear()
	has_active_destination = false
	if map_viewport_container:
		map_viewport_container.queue_redraw()


func obtener_pois() -> Array[Dictionary]:
	return _pois_cacheados


func forzar_reescaneo() -> void:
	_last_scene_ref = get_tree().current_scene if get_tree() else null
	_escanear_red_vial()
	_escanear_pois_mundo()
	_escanear_jugadores_remotos()
	_actualizar_posicion_local()
	if map_viewport_container:
		map_viewport_container.queue_redraw()


func enfocar_posicion_3d(pos_3d: Vector3) -> void:
	var target_2d := _world_to_map(pos_3d)
	siguiendo_jugador = false
	camera_center_2d = target_2d
	offset_paneo = Vector2.ZERO
	if map_viewport_container:
		map_viewport_container.queue_redraw()


func _load_custom_fonts() -> void:
	if ResourceLoader.exists(FONT_MODERNIZ_PATH):
		loaded_font = load(FONT_MODERNIZ_PATH) as Font
	if ResourceLoader.exists(FONT_CREATO_PATH):
		label_font = load(FONT_CREATO_PATH) as Font
	elif loaded_font:
		label_font = loaded_font


func _cargar_iconos_poi() -> void:
	for clave in RUTA_ICONOS.keys():
		var ruta: String = str(RUTA_ICONOS[clave])
		if ResourceLoader.exists(ruta):
			var tex := load(ruta) as Texture2D
			if tex:
				_iconos_poi[clave] = tex


func _apply_glassmorphic_style() -> void:
	if modo_embebido:
		custom_minimum_size = Vector2.ZERO
		var sb_emb := StyleBoxFlat.new()
		sb_emb.bg_color = Color(0.04, 0.05, 0.07, 1.0)
		sb_emb.set_border_width_all(1)
		sb_emb.border_color = Color(0.78, 0.81, 0.85, 0.18)
		sb_emb.set_corner_radius_all(12)
		sb_emb.set_content_margin_all(0)
		add_theme_stylebox_override("panel", sb_emb)
		return

	custom_minimum_size = Vector2(1100, 680)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.08, 0.94)
	style.set_border_width_all(1)
	style.border_color = Color(0.88, 0.68, 0.28, 0.45)
	style.set_corner_radius_all(16)
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	add_theme_stylebox_override("panel", style)


func _build_ui_layout() -> void:
	if modo_embebido:
		map_viewport_container = Control.new()
		map_viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		map_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map_viewport_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
		map_viewport_container.clip_contents = true
		map_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
		map_viewport_container.draw.connect(_on_map_draw)
		map_viewport_container.gui_input.connect(_on_map_gui_input)
		add_child(map_viewport_container)
		return

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 18)
	add_child(main_vbox)

	title_label = Label.new()
	title_label.text = "MAPA DEL MUNDO Y GPS"
	title_label.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.96))
	title_label.add_theme_font_size_override("font_size", 40)
	if loaded_font:
		title_label.add_theme_font_override("font", loaded_font)
	main_vbox.add_child(title_label)

	var content_hbox := HBoxContainer.new()
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_hbox.add_theme_constant_override("separation", 24)
	main_vbox.add_child(content_hbox)

	map_viewport_container = Control.new()
	map_viewport_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_viewport_container.size_flags_stretch_ratio = 2.4
	map_viewport_container.custom_minimum_size = Vector2(640, 420)
	map_viewport_container.clip_contents = true
	map_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	map_viewport_container.draw.connect(_on_map_draw)
	map_viewport_container.gui_input.connect(_on_map_gui_input)
	content_hbox.add_child(map_viewport_container)

	var info_panel := VBoxContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.add_theme_constant_override("separation", 14)
	content_hbox.add_child(info_panel)

	var inst_header := Label.new()
	inst_header.text = "NAVEGACIÓN"
	inst_header.add_theme_font_size_override("font_size", 26)
	inst_header.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	if loaded_font:
		inst_header.add_theme_font_override("font", loaded_font)
	info_panel.add_child(inst_header)

	instruction_label = Label.new()
	instruction_label.text = "• Desliza para explorar el mapa"
	instruction_label.add_theme_font_size_override("font_size", 22)
	instruction_label.add_theme_color_override("font_color", Color(0.88, 0.90, 0.94, 0.95))
	instruction_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if label_font:
		instruction_label.add_theme_font_override("font", label_font)
	info_panel.add_child(instruction_label)

	distance_label = Label.new()
	distance_label.text = "Distancia: ---"
	distance_label.add_theme_font_size_override("font_size", 22)
	distance_label.add_theme_color_override("font_color", Color(0.88, 0.68, 0.28, 0.95))
	info_panel.add_child(distance_label)

	var btn_hbox := HBoxContainer.new()
	btn_hbox.add_theme_constant_override("separation", 16)
	main_vbox.add_child(btn_hbox)

	btn_calculate_route = _create_action_button("CALCULAR RUTA", Color(0.88, 0.68, 0.28, 0.92), Color(0.06, 0.07, 0.08, 1.0))
	btn_calculate_route.pressed.connect(_on_btn_calculate_pressed)
	btn_hbox.add_child(btn_calculate_route)

	btn_center_map = _create_action_button("CENTRAR", Color(0.09, 0.11, 0.14, 0.92), Color(0.92, 0.94, 0.97, 1.0))
	btn_center_map.pressed.connect(centrar_en_jugador)
	btn_hbox.add_child(btn_center_map)

	btn_close = _create_action_button("CERRAR", Color(0.78, 0.28, 0.26, 0.95), Color(1.0, 1.0, 1.0, 1.0))
	btn_close.pressed.connect(animate_close)
	btn_hbox.add_child(btn_close)


func _create_action_button(text: String, bg_color: Color, txt_color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 68)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var btn_st := StyleBoxFlat.new()
	btn_st.bg_color = bg_color
	btn_st.set_border_width_all(1)
	btn_st.border_color = Color(0.78, 0.81, 0.85, 0.25)
	btn_st.set_corner_radius_all(10)

	var btn_hover := btn_st.duplicate() as StyleBoxFlat
	btn_hover.bg_color = bg_color.lightened(0.12)

	btn.add_theme_stylebox_override("normal", btn_st)
	btn.add_theme_stylebox_override("hover", btn_hover)
	btn.add_theme_stylebox_override("pressed", btn_st)
	btn.add_theme_color_override("font_color", txt_color)
	btn.add_theme_font_size_override("font_size", 24)
	if loaded_font:
		btn.add_theme_font_override("font", loaded_font)
	return btn


func animate_open() -> void:
	scale = Vector2(0.92, 0.92)
	modulate.a = 0.0
	pivot_offset = size * 0.5
	var tw := get_tree().create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func animate_close() -> void:
	var tw := get_tree().create_tween().set_parallel(true)
	tw.tween_property(self, "scale", Vector2(0.92, 0.92), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.20)
	tw.chain().tween_callback(queue_free)


func _on_map_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_press_start_pos = st.position
			_press_moved_dist = 0.0
		elif _press_moved_dist < 14.0:
			_procesar_tap_mapa(st.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_press_moved_dist += drag.relative.length()
		camera_center_2d -= drag.relative / maxf(zoom_factor, 0.01)
		siguiendo_jugador = false
		map_viewport_container.queue_redraw()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = mb.pressed
			if mb.pressed:
				_press_start_pos = mb.position
				_press_moved_dist = 0.0
			elif _press_moved_dist < 12.0:
				_procesar_tap_mapa(mb.position)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_in()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_out()
	elif event is InputEventMouseMotion and _arrastrando:
		var mm := event as InputEventMouseMotion
		_press_moved_dist += mm.relative.length()
		camera_center_2d -= mm.relative / maxf(zoom_factor, 0.01)
		siguiendo_jugador = false
		map_viewport_container.queue_redraw()
	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		set_zoom(zoom_factor * mg.factor)


func _procesar_tap_mapa(tap_pos: Vector2) -> void:
	if not map_viewport_container:
		return
	var origin := map_viewport_container.size * 0.5
	var mejor_poi: Dictionary = {}
	var mejor_dist: float = 34.0
	for poi in _pois_cacheados:
		var scr_pos := _map_to_screen(poi["pos_2d"] as Vector2, origin)
		var d := tap_pos.distance_to(scr_pos)
		if d < mejor_dist:
			mejor_dist = d
			mejor_poi = poi
	if not mejor_poi.is_empty():
		poi_selected.emit(mejor_poi)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_anim_time += delta
	# Si cambió la escena/mapa activo, reescanear carreteras y POIs automáticamente
	var cur_scene: Node = get_tree().current_scene if get_tree() else null
	if cur_scene != _last_scene_ref:
		_last_scene_ref = cur_scene
		_geo_ciudad_escaneada = false
		_escanear_red_vial()
		_escanear_pois_mundo()
		_escanear_jugadores_remotos()

	_actualizar_posicion_local()

	_poi_scan_timer += delta
	if _poi_scan_timer >= 3.0:
		_poi_scan_timer = 0.0
		_escanear_pois_mundo()

	_road_scan_timer += delta
	if visible and _road_scan_timer >= 3.0:
		_road_scan_timer = 0.0
		_escanear_red_vial()

	_remote_scan_timer += delta
	if _remote_scan_timer >= 0.5:
		_remote_scan_timer = 0.0
		_escanear_jugadores_remotos()

	# Throttle de redibujado: 20 Hz al mover/panear/zoom, 4 Hz en reposo
	_redraw_timer += delta
	if map_viewport_container and visible:
		var movio := (
			player_pos_2d.distance_squared_to(_last_draw_pos) > 0.25
			or absf(player_rotation_rad - _last_draw_rot) > 0.015
			or absf(zoom_factor - _last_draw_zoom) > 0.005
			or offset_paneo.distance_squared_to(_last_draw_pan) > 1.0
			or _arrastrando
		)
		var intervalo := (0.065 if _es_movil else 0.05) if movio else (0.30 if _es_movil else 0.25)
		if _redraw_timer >= intervalo:
			_redraw_timer = 0.0
			_last_draw_pos = player_pos_2d
			_last_draw_rot = player_rotation_rad
			_last_draw_zoom = zoom_factor
			_last_draw_pan = camera_center_2d
			map_viewport_container.queue_redraw()


func _world_to_map(pos_3d: Vector3) -> Vector2:
	if gps_manager:
		return gps_manager.world_to_gps(pos_3d)
	return Vector2(pos_3d.x, pos_3d.z) * MAP_SCALE_DEFAULT


func _map_to_screen(pos_2d: Vector2, center_screen: Vector2) -> Vector2:
	return center_screen + (pos_2d - camera_center_2d) * zoom_factor


func _actualizar_posicion_local() -> void:
	if not is_instance_valid(target_3d):
		target_3d = _buscar_objetivo_local()
	if is_instance_valid(target_3d):
		player_pos_2d = _world_to_map(target_3d.global_position)
		if siguiendo_jugador:
			camera_center_2d = player_pos_2d
		var fwd := -target_3d.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() > 0.0001:
			player_rotation_rad = atan2(fwd.x, -fwd.z)
		else:
			player_rotation_rad = -target_3d.global_rotation.y


func _buscar_objetivo_local() -> Node3D:
	if not get_tree():
		return null
	for grp in ["vehiculo_jugador", "vehiculo", "jugador"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node3D and is_instance_valid(n):
				if not n.name.begins_with("Remoto") and not n.name.contains("Remota"):
					return n as Node3D
	return null


func _escanear_red_vial() -> void:
	var nuevas_rutas: Array[PackedVector2Array] = []
	var nodos_vistos: Dictionary = {}
	var tree := get_tree()

	if gps_manager and gps_manager.network_manager == null:
		for lane_pts in gps_manager.get_lanes_2d_polylines():
			if lane_pts.size() >= 2:
				nuevas_rutas.append(lane_pts)

	if tree:
		var tnm := tree.get_first_node_in_group("traffic_network_manager")
		if is_instance_valid(tnm):
			if _tnm_connected != tnm and tnm.has_signal("network_rebuilt"):
				if not tnm.network_rebuilt.is_connected(_on_traffic_network_rebuilt):
					tnm.network_rebuilt.connect(_on_traffic_network_rebuilt)
				_tnm_connected = tnm
			var lista_carriles: Array = []
			if tnm.has_method("get_all_lanes"):
				var gl = tnm.call("get_all_lanes")
				if gl is Array:
					lista_carriles.append_array(gl)
			if "lanes" in tnm and tnm.lanes is Array:
				lista_carriles.append_array(tnm.lanes)
			if "all_paths" in tnm and tnm.all_paths is Array:
				lista_carriles.append_array(tnm.all_paths)
			for lane in lista_carriles:
				if not is_instance_valid(lane):
					continue
				var lid: int = lane.get_instance_id()
				if nodos_vistos.has(lid):
					continue
				nodos_vistos[lid] = true
				if lane.has_method("get_sampled_points"):
					var pts_3d: PackedVector3Array = lane.get_sampled_points(6.0)
					var pts_2d := PackedVector2Array()
					for p in pts_3d:
						pts_2d.append(_world_to_map(p))
					if pts_2d.size() >= 2:
						nuevas_rutas.append(pts_2d)
				elif lane is Path3D and (lane as Path3D).curve != null:
					var p3 := lane as Path3D
					var clen_p := p3.curve.get_baked_length()
					if clen_p > 1.0:
						var pts_2d := PackedVector2Array()
						var pasos_p := clampi(int(ceil(clen_p / 8.0)), 2, 48)
						for i in range(pasos_p + 1):
							var pt_w := p3.to_global(p3.curve.sample_baked(clen_p * float(i) / float(pasos_p)))
							pts_2d.append(_world_to_map(pt_w))
						nuevas_rutas.append(pts_2d)

		if tree.current_scene:
			var ctrl_carr := tree.current_scene.find_child("ControladorCarreteras", true, false)
			if ctrl_carr and "road_container" in ctrl_carr and is_instance_valid(ctrl_carr.road_container):
				for seg in ctrl_carr.road_container.get_segments():
					if seg and is_instance_valid(seg) and "curve" in seg and seg.curve:
						var sid: int = seg.get_instance_id()
						if nodos_vistos.has(sid):
							continue
						nodos_vistos[sid] = true
						var c: Curve3D = seg.curve
						var clen := c.get_baked_length()
						if clen > 0.5:
							var pts_seg := PackedVector2Array()
							var pasos := clampi(int(ceil(clen / 8.0)), 2, 32)
							for i in range(pasos + 1):
								var pt_l: Vector3 = c.sample_baked(clen * float(i) / float(pasos))
								var pt_w: Vector3 = seg.to_global(pt_l)
								pts_seg.append(_world_to_map(pt_w))
							nuevas_rutas.append(pts_seg)

			if nuevas_rutas.is_empty():
				# Fallback universal: cualquier Path3D con longitud > 4m en el mapa actual
				for node in tree.current_scene.find_children("*", "Path3D", true, false):
					var p3f := node as Path3D
					if p3f and is_instance_valid(p3f) and p3f.curve != null and p3f.curve.get_baked_length() > 4.0:
						var clen_f := p3f.curve.get_baked_length()
						var pts_f := PackedVector2Array()
						var pasos_f := clampi(int(ceil(clen_f / 10.0)), 2, 48)
						for i in range(pasos_f + 1):
							var pw := p3f.to_global(p3f.curve.sample_baked(clen_f * float(i) / float(pasos_f)))
							pts_f.append(_world_to_map(pw))
						nuevas_rutas.append(pts_f)

	var cambio := (nuevas_rutas.size() != _last_road_count) or (nuevas_rutas.is_empty() != _rutas_viales_cacheadas.is_empty())
	_rutas_viales_cacheadas = nuevas_rutas
	_last_road_count = nuevas_rutas.size()
	_construir_conectores_cruces()
	if not _geo_ciudad_escaneada or cambio:
		_escanear_geometria_ciudad()
	if cambio and map_viewport_container:
		map_viewport_container.queue_redraw()


func _construir_conectores_cruces() -> void:
	_intersecciones_viales_2d.clear()
	var max_ext: int = 140 if _es_movil else 220
	var extremos: Array[Vector2] = []
	for ruta in _rutas_viales_cacheadas:
		if ruta.size() >= 2:
			extremos.append(ruta[0])
			extremos.append(ruta[ruta.size() - 1])
			if extremos.size() >= max_ext:
				break
	var n := extremos.size()
	for i in range(n):
		var a: Vector2 = extremos[i]
		for j in range(i + 1, n):
			var b: Vector2 = extremos[j]
			var d2 := a.distance_squared_to(b)
			if d2 >= 4.0 and d2 <= 1936.0:
				_intersecciones_viales_2d.append(PackedVector2Array([a, b]))


func _extraer_huella_aabb_xz(nodo: Node3D) -> Dictionary:
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	var max_y := -INF
	var min_y := INF
	var encontro := false
	var meshes: Array = nodo.find_children("*", "MeshInstance3D", true, false)
	if nodo is MeshInstance3D:
		meshes.append(nodo)
	var max_m: int = 4 if _es_movil else 10
	var limit := mini(meshes.size(), max_m)
	for idx in range(limit):
		var mi := meshes[idx] as MeshInstance3D
		if not is_instance_valid(mi) or not mi.visible or mi.mesh == null:
			continue
		var aabb := mi.mesh.get_aabb()
		if aabb.size.length_squared() < 0.01:
			continue
		var xf := mi.global_transform
		for cx in range(2):
			for cy in range(2):
				for cz in range(2):
					var corner := Vector3(
						aabb.position.x + (aabb.size.x if cx == 1 else 0.0),
						aabb.position.y + (aabb.size.y if cy == 1 else 0.0),
						aabb.position.z + (aabb.size.z if cz == 1 else 0.0)
					)
					var w := xf * corner
					min_x = minf(min_x, w.x)
					max_x = maxf(max_x, w.x)
					min_z = minf(min_z, w.z)
					max_z = maxf(max_z, w.z)
					min_y = minf(min_y, w.y)
					max_y = maxf(max_y, w.y)
					encontro = true
	if not encontro:
		return {}
	var wx := max_x - min_x
	var wz := max_z - min_z
	var wy := maxf(max_y - min_y, 2.0)
	if wx < 3.2 or wz < 3.2 or wx > 160.0 or wz > 160.0:
		return {}
	var poly := PackedVector2Array([
		Vector2(min_x, min_z),
		Vector2(max_x, min_z),
		Vector2(max_x, max_z),
		Vector2(min_x, max_z)
	])
	return {"poly": poly, "alto": clampf(wy, 2.5, 45.0)}


func _escanear_geometria_ciudad() -> void:
	_zonas_agua_2d.clear()
	_zonas_asfalto_2d.clear()
	_edificios_2d.clear()
	_vegetacion_2d.clear()
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var escena := tree.current_scene

	# 1. Cuerpos de agua reales
	var ctrl_agua := escena.find_child("ControladorAgua", true, false)
	if is_instance_valid(ctrl_agua):
		for ch in ctrl_agua.find_children("*", "MeshInstance3D", true, false):
			var mi := ch as MeshInstance3D
			if is_instance_valid(mi) and mi.visible and mi.mesh != null:
				var d_a := _extraer_huella_aabb_xz(mi)
				if not d_a.is_empty():
					_zonas_agua_2d.append(d_a["poly"] as PackedVector2Array)

	# 2. Parqueaderos y zonas de concreto
	var ctrl_est := escena.find_child("ControladorEstacionamientos", true, false)
	if is_instance_valid(ctrl_est):
		var ests = ctrl_est.get("_estacionamientos")
		if ests is Array:
			for est in ests:
				if est is Dictionary and est.has("puntos") and est["puntos"] is Array:
					var pts_p := PackedVector2Array()
					for pt3 in est["puntos"]:
						if pt3 is Vector3:
							pts_p.append(_world_to_map(pt3 as Vector3))
					if pts_p.size() >= 3:
						_zonas_asfalto_2d.append(pts_p)

	var ctrl_conc := escena.find_child("ControladorConcreto", true, false)
	if is_instance_valid(ctrl_conc):
		var zonas_c = ctrl_conc.get("_zonas")
		if zonas_c is Array:
			for zc in zonas_c:
				if zc is Dictionary and zc.has("puntos") and zc["puntos"] is Array:
					var pts_c := PackedVector2Array()
					for pt3 in zc["puntos"]:
						if pt3 is Vector3:
							pts_c.append(_world_to_map(pt3 as Vector3))
					if pts_c.size() >= 3:
						_zonas_asfalto_2d.append(pts_c)

	# 3. Edificios, casas, fábricas y bodegas reales (con presupuesto de tiempo para no trabar en móvil)
	var t_ini := Time.get_ticks_msec()
	var max_ed: int = 110 if _es_movil else 220
	var presupuesto_ms: int = 14 if _es_movil else 28
	var cont_obj := escena.find_child("ContenedorObjetos_Editor", true, false)
	if is_instance_valid(cont_obj):
		var count_ed := 0
		for obj in cont_obj.get_children():
			if count_ed >= max_ed or (Time.get_ticks_msec() - t_ini) >= presupuesto_ms:
				break
			if not (obj is Node3D) or not (obj as Node3D).visible:
				continue
			var nm := obj.name.to_lower()
			if "arbol" in nm or "palma" in nm or "pino" in nm or "arbusto" in nm or "poste" in nm or "senal" in nm or "semaforo" in nm or "bolardo" in nm or "cono" in nm:
				continue
			var huella := _extraer_huella_aabb_xz(obj as Node3D)
			if not huella.is_empty():
				_edificios_2d.append(huella)
				count_ed += 1

	# 4. Zonas de vegetación / arboledas reales (muestreadas para rendimiento fluido)
	var max_veg: int = 90 if _es_movil else 260
	var cont_veg := escena.find_child("ContenedorMultiMesh_Vegetacion", true, false)
	if is_instance_valid(cont_veg):
		for mm_node in cont_veg.find_children("*", "MultiMeshInstance3D", true, false):
			var mmi := mm_node as MultiMeshInstance3D
			if not is_instance_valid(mmi) or mmi.multimesh == null:
				continue
			var total_inst: int = mmi.multimesh.instance_count
			if total_inst <= 0:
				continue
			var paso_v: int = maxi(1, int(ceil(float(total_inst) / (60.0 if _es_movil else 130.0))))
			var xf_mmi := mmi.global_transform
			for i in range(0, total_inst, paso_v):
				if _vegetacion_2d.size() >= max_veg:
					break
				var pos_w := (xf_mmi * mmi.multimesh.get_instance_transform(i)).origin
				_vegetacion_2d.append({"pos": _world_to_map(pos_w), "radio": 11.0})

	_geo_ciudad_escaneada = true


func _on_traffic_network_rebuilt() -> void:
	_escanear_red_vial()


func _escanear_pois_mundo() -> void:
	_pois_cacheados.clear()
	var tree := get_tree()
	if not tree:
		return

	# 1. Gasolineras
	for g in tree.get_nodes_in_group("estaciones_gasolina"):
		if g is Node3D and is_instance_valid(g):
			_agregar_poi_unico("gasolinera", "Gasolinera", g.global_position)

	# 2. Mecánico / Taller
	for m in tree.get_nodes_in_group("servicio_mecanico"):
		if m is Node3D and is_instance_valid(m):
			_agregar_poi_unico("mecanico", "Mecánico", m.global_position)
	for gz in tree.get_nodes_in_group("zona_garaje_prueba"):
		if gz is Node3D and is_instance_valid(gz):
			_agregar_poi_unico("mecanico", "Taller", gz.global_position)

	# 3. Mensajería (base)
	for ms in tree.get_nodes_in_group("mensajero_sistema"):
		if ms is Node3D and is_instance_valid(ms):
			_agregar_poi_unico("mensajeria", "Mensajería", ms.global_position)

	# 4. Puntos de Carga / Descarga
	for pc in tree.get_nodes_in_group("puntos_carga_descarga"):
		if pc is Node3D and is_instance_valid(pc):
			var tp: int = int(pc.get("tipo_punto")) if "tipo_punto" in pc else 0
			var cat := "descarga" if tp == 1 else "carga"
			var nom := "Descarga" if tp == 1 else "Carga"
			_agregar_poi_unico(cat, nom, pc.global_position)

	# 5. Estacionamientos, Alquiler de Tráiler y Zonas interactivas en escena
	if tree.current_scene:
		var ctrl_est := tree.current_scene.find_child("ControladorEstacionamientos", true, false)
		if ctrl_est:
			for ch in ctrl_est.get_children():
				if ch is Node3D and is_instance_valid(ch):
					_agregar_poi_unico("estacionamiento", "Parqueo", ch.global_position)

		for nodo in tree.current_scene.find_children("*", "Node3D", true, false):
			if not is_instance_valid(nodo):
				continue
			var scr = nodo.get_script()
			if scr == null:
				continue
			var spath: String = str(scr.resource_path)
			if spath.ends_with("ZonaAlquilerTrailer.gd"):
				_agregar_poi_unico("alquiler_trailer", "Alquiler Tráiler", nodo.global_position)
			elif spath.ends_with("ZonaCargaInteractiva.gd"):
				var t_zona := str(nodo.get("tipo_zona")).to_lower() if "tipo_zona" in nodo else ""
				if t_zona.contains("descarga"):
					_agregar_poi_unico("descarga", "Descarga", nodo.global_position)
				else:
					_agregar_poi_unico("carga", "Carga", nodo.global_position)
			elif spath.ends_with("BaseMensajero.gd"):
				_agregar_poi_unico("mensajeria", "Mensajería", nodo.global_position)
			elif spath.ends_with("CasaSpawnPoint.gd"):
				_agregar_poi_unico("estacionamiento", "Casa / Spawn", nodo.global_position)

		var spawn_casa := tree.current_scene.find_child("CasaSpawnPoint", true, false)
		if spawn_casa is Node3D and is_instance_valid(spawn_casa):
			_agregar_poi_unico("estacionamiento", "Casa / Spawn", (spawn_casa as Node3D).global_position)


func _agregar_poi_unico(tipo: String, etiqueta: String, pos_3d: Vector3) -> void:
	for ex in _pois_cacheados:
		if str(ex["tipo"]) == tipo and (ex["pos_3d"] as Vector3).distance_squared_to(pos_3d) < 36.0:
			return
	_pois_cacheados.append({
		"tipo": tipo,
		"etiqueta": etiqueta,
		"pos_3d": pos_3d,
		"pos_2d": _world_to_map(pos_3d)
	})


func _escanear_jugadores_remotos() -> void:
	_remote_players_cache.clear()
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return

	var mp_mgr := tree.current_scene.find_child("MultiplayerManager", true, false)
	var net := get_node_or_null("/root/Network")
	var nombres_net: Dictionary = net.nombres_jugadores if (net and "nombres_jugadores" in net and net.nombres_jugadores is Dictionary) else {}
	var mi_peer_id: int = multiplayer.get_unique_id() if (multiplayer and multiplayer.has_multiplayer_peer()) else -1
	var vistos_pids: Dictionary = {}

	# Contenedores reales de MultiplayerManager.gd (hijos de current_scene) + fallback legado
	var contenedores: Array[Dictionary] = []
	for spec in [
		{"root": tree.current_scene, "name": "ContenedorVehiculos", "veh": true},
		{"root": tree.current_scene, "name": "ContenedorJugadores", "veh": false},
		{"root": mp_mgr, "name": "VehiculosRemotos", "veh": true},
		{"root": mp_mgr, "name": "JugadoresRemotos", "veh": false},
	]:
		var r_node: Node = spec["root"]
		if is_instance_valid(r_node):
			var c_node := r_node.get_node_or_null(str(spec["name"]))
			if c_node:
				contenedores.append({"node": c_node, "veh": bool(spec["veh"])})

	for entry in contenedores:
		var cont: Node = entry["node"]
		var es_veh: bool = bool(entry["veh"])
		for ch in cont.get_children():
			if not (ch is Node3D) or not is_instance_valid(ch):
				continue
			var n3 := ch as Node3D
			if not n3.visible:
				continue
			var pid := _extraer_peer_id(n3.name)
			if pid > 0 and pid == mi_peer_id:
				continue
			if pid > 0 and vistos_pids.has(pid):
				continue
			var nombre_p := ""
			var lbl3d := n3.get_node_or_null("NombreJugador3D") as Label3D
			if lbl3d and not lbl3d.text.strip_edges().is_empty():
				nombre_p = lbl3d.text.strip_edges()
			elif pid > 0 and nombres_net.has(pid):
				nombre_p = str(nombres_net[pid]).strip_edges()
			if nombre_p.is_empty():
				nombre_p = "Jugador %d" % pid if pid > 0 else "Conductor"
			if pid > 0:
				vistos_pids[pid] = true
			_remote_players_cache.append({
				"nombre": nombre_p,
				"pos_2d": _world_to_map(n3.global_position),
				"es_vehiculo": es_veh
			})


func _extraer_peer_id(nombre_nodo: String) -> int:
	var partes := nombre_nodo.split("_")
	for i in range(partes.size() - 1, -1, -1):
		if partes[i].is_valid_int():
			return int(partes[i])
	return -1


func _obtener_checkpoints_mensajero() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var tree := get_tree()
	if not tree:
		return lista

	var mensajero := tree.get_first_node_in_group("mensajero_sistema")
	if mensajero:
		var m_activa = mensajero.get("mision_activa")
		if m_activa is Dictionary and m_activa.has("destino") and m_activa["destino"] is Vector3:
			var dest_act: Vector3 = m_activa["destino"]
			if dest_act != Vector3.ZERO:
				lista.append({
					"pos_3d": dest_act,
					"pos_2d": _world_to_map(dest_act),
					"numero": 1,
					"activo": true,
					"titulo": "Entrega Actual"
				})
		var pendientes = mensajero.get("destinos_pendientes")
		if pendientes is Array:
			var idx := 2 if not lista.is_empty() else 1
			for p in pendientes:
				if p is Vector3 and p != Vector3.ZERO:
					if not lista.is_empty() and (lista[0]["pos_3d"] as Vector3).distance_squared_to(p) < 4.0:
						continue
					lista.append({
						"pos_3d": p,
						"pos_2d": _world_to_map(p),
						"numero": idx,
						"activo": false,
						"titulo": "Parada #%d" % idx
					})
					idx += 1

	if tree.root.has_meta("destino_gps_mapa"):
		var dest_meta = tree.root.get_meta("destino_gps_mapa")
		if dest_meta is Dictionary and dest_meta.has("pos") and dest_meta["pos"] is Vector3:
			var p_meta: Vector3 = dest_meta["pos"]
			lista.append({
				"pos_3d": p_meta,
				"pos_2d": _world_to_map(p_meta),
				"numero": 0,
				"activo": true,
				"titulo": str(dest_meta.get("nombre", "Destino"))
			})
	return lista


func _obtener_ruta_3d_activa() -> PackedVector2Array:
	if not current_route_2d.is_empty():
		return current_route_2d
	var tree := get_tree()
	if not tree:
		return PackedVector2Array()
	var cel := get_node_or_null("/root/CelularUI")
	if not cel and tree.current_scene:
		cel = tree.current_scene.find_child("CelularUI", true, false)
	if cel:
		var ra = cel.get("ruta_activa_3d")
		if ra is PackedVector3Array and (ra as PackedVector3Array).size() >= 2:
			var res_a := PackedVector2Array()
			for p in (ra as PackedVector3Array):
				res_a.append(_world_to_map(p))
			return res_a
		var wr = cel.get("waze_route")
		if wr is PackedVector3Array and (wr as PackedVector3Array).size() >= 2:
			var res := PackedVector2Array()
			for p in (wr as PackedVector3Array):
				res.append(_world_to_map(p))
			return res
	return PackedVector2Array()


func _on_map_draw() -> void:
	if not map_viewport_container:
		return

	var sz := map_viewport_container.size
	var origin := sz * 0.5

	# 1. Fondo cartográfico verde-pizarra oscuro (estilo GPS/GTA V Dark)
	map_viewport_container.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.062, 0.080, 0.082, 1.0), true)

	# 2. Cuadrícula táctica de doble nivel (secundaria fina + principal con cruces)
	var step := maxf(36.0, 76.0 * zoom_factor)
	var major_step := step * 4.0
	var off_grid := Vector2(fmod(origin.x - camera_center_2d.x * zoom_factor, step), fmod(origin.y - camera_center_2d.y * zoom_factor, step))
	if off_grid.x < 0.0: off_grid.x += step
	if off_grid.y < 0.0: off_grid.y += step
	var off_maj := Vector2(fmod(origin.x - camera_center_2d.x * zoom_factor, major_step), fmod(origin.y - camera_center_2d.y * zoom_factor, major_step))
	if off_maj.x < 0.0: off_maj.x += major_step
	if off_maj.y < 0.0: off_maj.y += major_step

	var gx := off_grid.x
	while gx < sz.x:
		map_viewport_container.draw_line(Vector2(gx, 0.0), Vector2(gx, sz.y), Color(0.32, 0.40, 0.44, 0.07), 1.0)
		gx += step
	var gy := off_grid.y
	while gy < sz.y:
		map_viewport_container.draw_line(Vector2(0.0, gy), Vector2(sz.x, gy), Color(0.32, 0.40, 0.44, 0.07), 1.0)
		gy += step

	var mx := off_maj.x
	while mx < sz.x:
		map_viewport_container.draw_line(Vector2(mx, 0.0), Vector2(mx, sz.y), Color(0.45, 0.55, 0.62, 0.12), 1.0)
		mx += major_step
	var my := off_maj.y
	while my < sz.y:
		map_viewport_container.draw_line(Vector2(0.0, my), Vector2(sz.x, my), Color(0.45, 0.55, 0.62, 0.12), 1.0)
		my += major_step

	# 2.5 Capas reales del terreno: vegetación, agua y plataformas de parqueo/concreto
	var col_veg := Color(0.095, 0.175, 0.125, 0.44)
	for vg in _vegetacion_2d:
		var vp_s := _map_to_screen(vg["pos"] as Vector2, origin)
		var vr: float = clampf(float(vg["radio"]) * zoom_factor, 4.0, 26.0)
		if vp_s.x < -vr or vp_s.y < -vr or vp_s.x > sz.x + vr or vp_s.y > sz.y + vr:
			continue
		map_viewport_container.draw_circle(vp_s, vr, col_veg)

	for poly_ag in _zonas_agua_2d:
		var pa_scr := PackedVector2Array()
		for pt in poly_ag:
			pa_scr.append(_map_to_screen(pt, origin))
		if pa_scr.size() >= 3:
			map_viewport_container.draw_colored_polygon(pa_scr, Color(0.06, 0.22, 0.36, 0.94))
			var pa_loop := pa_scr.duplicate()
			pa_loop.append(pa_scr[0])
			map_viewport_container.draw_polyline(pa_loop, Color(0.20, 0.48, 0.68, 0.55), 1.8, true)

	for poly_asf in _zonas_asfalto_2d:
		var pas_scr := PackedVector2Array()
		for pt in poly_asf:
			pas_scr.append(_map_to_screen(pt, origin))
		if pas_scr.size() >= 3:
			map_viewport_container.draw_colored_polygon(pas_scr, Color(0.115, 0.135, 0.165, 0.92))
			var pas_loop := pas_scr.duplicate()
			pas_loop.append(pas_scr[0])
			map_viewport_container.draw_polyline(pas_loop, Color(0.28, 0.33, 0.42, 0.50), 1.4, true)

	# 3. Red vial continua (tramos + conectores de cruce sin huecos)
	var w_borde := clampf(22.0 * zoom_factor, 9.0, 34.0)
	var w_calzada := clampf(16.0 * zoom_factor, 6.5, 25.0)
	var w_centro := clampf(1.6 * zoom_factor, 1.1, 2.8)
	var polylines_scr: Array[PackedVector2Array] = []
	for lane_pts in _rutas_viales_cacheadas:
		if lane_pts.size() >= 2:
			var tr_pts := PackedVector2Array()
			for pt in lane_pts:
				tr_pts.append(_map_to_screen(pt, origin))
			polylines_scr.append(tr_pts)
	for inter_pts in _intersecciones_viales_2d:
		if inter_pts.size() >= 2:
			var tr_i := PackedVector2Array()
			for pt in inter_pts:
				tr_i.append(_map_to_screen(pt, origin))
			polylines_scr.append(tr_i)

	# Pasada 1: contorno exterior / aceras
	var col_borde := Color(0.032, 0.042, 0.056, 0.98)
	for tr_pts in polylines_scr:
		map_viewport_container.draw_polyline(tr_pts, col_borde, w_borde, true)
		map_viewport_container.draw_circle(tr_pts[0], w_borde * 0.5, col_borde)
		map_viewport_container.draw_circle(tr_pts[tr_pts.size() - 1], w_borde * 0.5, col_borde)

	# Pasada 2: calzada principal luminosa
	var col_calzada := Color(0.22, 0.26, 0.33, 0.98)
	for tr_pts in polylines_scr:
		map_viewport_container.draw_polyline(tr_pts, col_calzada, w_calzada, true)
		map_viewport_container.draw_circle(tr_pts[0], w_calzada * 0.5, col_calzada)
		map_viewport_container.draw_circle(tr_pts[tr_pts.size() - 1], w_calzada * 0.5, col_calzada)

	# Pasada 3: línea central ámbar suave
	if zoom_factor >= 0.35:
		var col_linea_c := Color(0.88, 0.68, 0.28, 0.38)
		for lane_pts in _rutas_viales_cacheadas:
			if lane_pts.size() >= 2:
				var tr_c := PackedVector2Array()
				for pt in lane_pts:
					tr_c.append(_map_to_screen(pt, origin))
				map_viewport_container.draw_polyline(tr_c, col_linea_c, w_centro, true)

	# 3.5 Edificios 2.5D reales con sombra proyectada y techo elevado (estilo Apple Maps / GTA V)
	for ed in _edificios_2d:
		var poly_w: PackedVector2Array = ed["poly"] as PackedVector2Array
		var alto_ed: float = float(ed["alto"])
		var elev_px: float = clampf(alto_ed * 0.22 * zoom_factor, 2.0, 10.0)
		var base_scr := PackedVector2Array()
		var shadow_scr := PackedVector2Array()
		var roof_scr := PackedVector2Array()
		var fuera := true
		for pt in poly_w:
			var ps := _map_to_screen(pt, origin)
			if ps.x >= -40.0 and ps.y >= -40.0 and ps.x <= sz.x + 40.0 and ps.y <= sz.y + 40.0:
				fuera = false
			base_scr.append(ps)
			shadow_scr.append(ps + Vector2(elev_px * 0.85, elev_px * 1.05))
			roof_scr.append(ps + Vector2(-elev_px * 0.35, -elev_px * 0.65))
		if fuera or base_scr.size() < 3:
			continue
		map_viewport_container.draw_colored_polygon(shadow_scr, Color(0.015, 0.02, 0.03, 0.50))
		if not _es_movil:
			map_viewport_container.draw_colored_polygon(base_scr, Color(0.11, 0.14, 0.19, 0.96))
		map_viewport_container.draw_colored_polygon(roof_scr, Color(0.18, 0.22, 0.29, 0.98))
		if not _es_movil:
			var roof_loop := roof_scr.duplicate()
			roof_loop.append(roof_scr[0])
			map_viewport_container.draw_polyline(roof_loop, Color(0.45, 0.54, 0.68, 0.42), 1.2, true)

	# 4. Ruta activa GPS (glow ámbar automotriz + núcleo brillante)
	var ruta_2d := _obtener_ruta_3d_activa()
	if ruta_2d.size() >= 2:
		var r_pts := PackedVector2Array()
		for pt in ruta_2d:
			r_pts.append(_map_to_screen(pt, origin))
		var w_glow := clampf(16.0 * zoom_factor, 9.0, 24.0)
		var w_core := clampf(6.2 * zoom_factor, 3.2, 11.0)
		map_viewport_container.draw_polyline(r_pts, Color(0.88, 0.68, 0.28, 0.26), w_glow, true)
		map_viewport_container.draw_polyline(r_pts, Color(0.95, 0.74, 0.30, 0.98), w_core, true)
		map_viewport_container.draw_polyline(r_pts, Color(1.00, 0.94, 0.76, 0.92), clampf(2.2 * zoom_factor, 1.3, 4.0), true)

	# 5. POIs del mundo (pins con sombra, halo suave y pastilla moderna)
	for poi in _pois_cacheados:
		var scr_pos := _map_to_screen(poi["pos_2d"] as Vector2, origin)
		if scr_pos.x < -60 or scr_pos.y < -60 or scr_pos.x > sz.x + 60 or scr_pos.y > sz.y + 60:
			continue
		var tipo: String = str(poi["tipo"])
		var col: Color = COLORES_POI.get(tipo, Color.WHITE)
		map_viewport_container.draw_circle(scr_pos + Vector2(0.0, 3.0), 16.0, Color(0.0, 0.0, 0.0, 0.42))
		map_viewport_container.draw_circle(scr_pos, 18.0, Color(col.r, col.g, col.b, 0.14))
		map_viewport_container.draw_circle(scr_pos, 14.5, Color(0.06, 0.075, 0.10, 0.95))
		map_viewport_container.draw_arc(scr_pos, 14.5, 0.0, TAU, 28, col, 2.0, true)
		var tex: Texture2D = _iconos_poi.get(tipo, null) as Texture2D
		if tex:
			map_viewport_container.draw_texture_rect(tex, Rect2(scr_pos - Vector2(9.5, 9.5), Vector2(19.0, 19.0)), false, col)
		else:
			map_viewport_container.draw_circle(scr_pos, 5.5, col)
		if zoom_factor >= 0.62 and label_font:
			_dibujar_etiqueta(scr_pos + Vector2(0, 26), str(poi["etiqueta"]), Color(0.88, 0.91, 0.95, 0.92), 12)

	# 6. Checkpoints de mensajero y destino logístico
	var checkpoints := _obtener_checkpoints_mensajero()
	var pulso := 0.5 + 0.5 * sin(_anim_time * 4.5)
	for cp in checkpoints:
		var cp_scr := _map_to_screen(cp["pos_2d"] as Vector2, origin)
		var es_act: bool = bool(cp["activo"])
		var col_cp := Color(0.98, 0.72, 0.18, 1.0) if es_act else Color(0.42, 0.74, 0.96, 0.90)
		if es_act:
			map_viewport_container.draw_arc(cp_scr, 19.0 + pulso * 13.0, 0.0, TAU, 32, Color(col_cp.r, col_cp.g, col_cp.b, 0.65 - pulso * 0.45), 2.5, true)
		map_viewport_container.draw_circle(cp_scr + Vector2(0.0, 3.0), 17.0, Color(0.0, 0.0, 0.0, 0.45))
		map_viewport_container.draw_circle(cp_scr, 16.0, Color(0.07, 0.085, 0.11, 0.96))
		map_viewport_container.draw_arc(cp_scr, 16.0, 0.0, TAU, 28, col_cp, 2.5, true)
		var tex_cp: Texture2D = _iconos_poi.get("checkpoint", null) as Texture2D
		if tex_cp:
			map_viewport_container.draw_texture_rect(tex_cp, Rect2(cp_scr - Vector2(10, 10), Vector2(20, 20)), false, col_cp)
		var num_cp: int = int(cp["numero"])
		var dist_str := ""
		if is_instance_valid(target_3d):
			var d_m := target_3d.global_position.distance_to(cp["pos_3d"] as Vector3)
			dist_str = (" %.0fm" % d_m) if d_m < 1000.0 else (" %.1fkm" % (d_m / 1000.0))
		var txt_cp := ("#%d%s" % [num_cp, dist_str]) if num_cp > 0 else (str(cp["titulo"]) + dist_str)
		_dibujar_etiqueta(cp_scr + Vector2(0, -28), txt_cp, col_cp, 13)

	# 7. Jugadores remotos con halo cian y etiqueta pill
	for rp in _remote_players_cache:
		var rp_scr := _map_to_screen(rp["pos_2d"] as Vector2, origin)
		var col_rp := Color(0.24, 0.88, 0.96, 1.0)
		map_viewport_container.draw_circle(rp_scr, 15.0, Color(col_rp.r, col_rp.g, col_rp.b, 0.18))
		map_viewport_container.draw_circle(rp_scr, 9.5, Color(0.05, 0.06, 0.08, 0.96))
		map_viewport_container.draw_circle(rp_scr, 6.2, col_rp)
		map_viewport_container.draw_arc(rp_scr, 11.5, 0.0, TAU, 24, Color(col_rp.r, col_rp.g, col_rp.b, 0.72), 1.8, true)
		_dibujar_etiqueta(rp_scr + Vector2(0, -24), str(rp["nombre"]), Color(0.86, 0.97, 1.0, 0.98), 13)

	# 8. Jugador local (cono direccional + pulso radar + flecha con contorno + pill limpia)
	var me_scr := _map_to_screen(player_pos_2d, origin)
	var col_me := Color(0.95, 0.74, 0.28, 1.0)
	var cone_l := me_scr + Vector2(-26.0, -56.0).rotated(player_rotation_rad)
	var cone_r := me_scr + Vector2(26.0, -56.0).rotated(player_rotation_rad)
	map_viewport_container.draw_colored_polygon(PackedVector2Array([me_scr, cone_l, cone_r]), Color(0.95, 0.74, 0.28, 0.11))
	map_viewport_container.draw_circle(me_scr, 24.0 + pulso * 6.0, Color(0.95, 0.74, 0.28, 0.14 - pulso * 0.06))
	map_viewport_container.draw_arc(me_scr, 22.0 + pulso * 8.0, 0.0, TAU, 32, Color(0.95, 0.74, 0.28, 0.35 - pulso * 0.20), 1.6, true)

	var arrow_sz := 19.0
	var p1 := me_scr + Vector2(0, -arrow_sz).rotated(player_rotation_rad)
	var p2 := me_scr + Vector2(-arrow_sz * 0.74, arrow_sz * 0.84).rotated(player_rotation_rad)
	var p3 := me_scr + Vector2(0, arrow_sz * 0.42).rotated(player_rotation_rad)
	var p4 := me_scr + Vector2(arrow_sz * 0.74, arrow_sz * 0.84).rotated(player_rotation_rad)
	var pts_arrow := PackedVector2Array([p1, p2, p3, p4])
	map_viewport_container.draw_colored_polygon(pts_arrow, col_me)
	map_viewport_container.draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(0.04, 0.05, 0.07, 0.95), 2.2, true)

	var mi_nombre := "TU"
	var du := get_node_or_null("/root/DatosUsuario")
	if du and "nombre_usuario" in du and not str(du.nombre_usuario).strip_edges().is_empty():
		mi_nombre = str(du.nombre_usuario).strip_edges()
	_dibujar_etiqueta(me_scr + Vector2(0, -34), mi_nombre, Color(0.98, 0.86, 0.46, 1.0), 16)

	# 9. HUD táctico sobre el lienzo: Brújula N (arriba izquierda) + Barra de escala (abajo izquierda)
	_dibujar_brujula_y_escala(sz)


func _dibujar_brujula_y_escala(sz: Vector2) -> void:
	var f: Font = label_font if label_font else ThemeDB.fallback_font
	if f == null:
		return
	# Brújula Norte compacta
	var c_pos := Vector2(36.0, 36.0)
	map_viewport_container.draw_circle(c_pos, 20.0, Color(0.05, 0.06, 0.08, 0.86))
	map_viewport_container.draw_arc(c_pos, 20.0, 0.0, TAU, 28, Color(0.78, 0.81, 0.85, 0.28), 1.4, true)
	var n_tip := c_pos + Vector2(0.0, -13.0)
	var n_l := c_pos + Vector2(-4.5, -2.0)
	var n_r := c_pos + Vector2(4.5, -2.0)
	map_viewport_container.draw_colored_polygon(PackedVector2Array([n_tip, n_l, n_r]), Color(0.92, 0.34, 0.30, 0.95))
	var s_tip := c_pos + Vector2(0.0, 12.0)
	map_viewport_container.draw_colored_polygon(PackedVector2Array([s_tip, n_l, n_r]), Color(0.70, 0.75, 0.82, 0.55))
	var sz_n := f.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	map_viewport_container.draw_string(f, c_pos + Vector2(-sz_n.x * 0.5, 29.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.88, 0.68, 0.28, 0.95))

	# Barra de escala métrica dinámica (abajo izquierda)
	var metros_barra := 100.0
	var px_por_metro := zoom_factor
	if px_por_metro > 0.001:
		var raw_m := 96.0 / px_por_metro
		if raw_m >= 500.0:
			metros_barra = 500.0
		elif raw_m >= 250.0:
			metros_barra = 250.0
		elif raw_m >= 100.0:
			metros_barra = 100.0
		elif raw_m >= 50.0:
			metros_barra = 50.0
		else:
			metros_barra = 25.0
	var ancho_px := clampf(metros_barra * px_por_metro, 42.0, 150.0)
	var base_esc := Vector2(20.0, sz.y - 22.0)
	var col_esc := Color(0.84, 0.88, 0.94, 0.82)
	map_viewport_container.draw_line(base_esc, base_esc + Vector2(ancho_px, 0.0), col_esc, 2.0)
	map_viewport_container.draw_line(base_esc + Vector2(0.0, -5.0), base_esc + Vector2(0.0, 2.0), col_esc, 2.0)
	map_viewport_container.draw_line(base_esc + Vector2(ancho_px, -5.0), base_esc + Vector2(ancho_px, 2.0), col_esc, 2.0)
	var txt_esc := "%d m" % int(metros_barra)
	map_viewport_container.draw_string(f, base_esc + Vector2(0.0, -8.0), txt_esc, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.86, 0.90, 0.95, 0.88))

	# Coordenadas actuales y zoom (abajo derecha, usando StyleBox cacheado)
	var txt_coord := "X:%d  Z:%d  ·  %d%%" % [int(round(player_pos_2d.x)), int(round(player_pos_2d.y)), int(round(zoom_factor * 100.0))]
	var sz_co := f.get_string_size(txt_coord, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var rect_co := Rect2(Vector2(sz.x - sz_co.x - 32.0, sz.y - 36.0), Vector2(sz_co.x + 18.0, 22.0))
	if _sb_coord_cache:
		map_viewport_container.draw_style_box(_sb_coord_cache, rect_co)
	map_viewport_container.draw_string(f, Vector2(rect_co.position.x + 9.0, rect_co.position.y + 15.0), txt_coord, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.86, 0.90, 0.95, 0.92))


func _dibujar_etiqueta(pos_centro: Vector2, texto: String, color_txt: Color, tam: int) -> void:
	var f: Font = label_font if label_font else ThemeDB.fallback_font
	if f == null or texto.is_empty():
		return
	var sz_t := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
	var pad := Vector2(10.0, 5.0)
	var rect := Rect2(pos_centro - Vector2(sz_t.x * 0.5 + pad.x, sz_t.y * 0.5 + pad.y), sz_t + pad * 2.0)
	if _sb_etiqueta_cache:
		_sb_etiqueta_cache.border_color = Color(color_txt.r, color_txt.g, color_txt.b, 0.45)
		map_viewport_container.draw_style_box(_sb_etiqueta_cache, rect)
	map_viewport_container.draw_string(f, pos_centro + Vector2(-sz_t.x * 0.5, sz_t.y * 0.30), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color_txt)


func _on_vehicle_position_updated(_vehicle_id: String, pos_2d: Vector2, rotation_rad: float) -> void:
	player_pos_2d = pos_2d
	if siguiendo_jugador:
		camera_center_2d = pos_2d
	player_rotation_rad = rotation_rad


func _on_route_updated(points_2d: PackedVector2Array, total_dist_m: float, instructions: Array) -> void:
	current_route_2d = points_2d
	if distance_label:
		distance_label.text = "Distancia: %.2f km" % (total_dist_m / 1000.0)
	if instruction_label:
		if not instructions.is_empty():
			instruction_label.text = "• " + str(instructions[0].get("instruction", ""))
		else:
			instruction_label.text = "• Ruta no disponible o sin maniobras."
	if points_2d.size() > 0:
		destination_pos_2d = points_2d[-1]
		has_active_destination = true


func _on_btn_calculate_pressed() -> void:
	if gps_manager and gps_manager.tracked_target_3d:
		var start_3d := gps_manager.tracked_target_3d.global_position
		var dest_3d := start_3d + Vector3(80, 0, -120)
		gps_manager.calculate_route(start_3d, dest_3d)


func _on_btn_center_pressed() -> void:
	centrar_en_jugador()
