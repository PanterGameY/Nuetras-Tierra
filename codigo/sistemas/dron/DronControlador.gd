extends Node3D
class_name DronControlador

# ══════════════════════════════════════════════════════════════════════════════
# DronControlador.gd — Dron Aéreo 3D Cinematográfico para Nuestra Tierra 2.0
# Modos: LIBRE, ÓRBITA 360°, SEGUIR, DRONIE, CENITAL, RUTA CINE (Waypoints), RTH
# Captura limpia mediante SubViewport sincronizado + Fotos + HUD Glassmorphic
# ══════════════════════════════════════════════════════════════════════════════

signal dron_aterrizado(media_nueva: bool)

enum ModoVuelo { LIBRE, ORBITA, SEGUIR, DRONIE, CENITAL, RUTA, RTH }
enum PerfilVelocidad { CINE, NORMAL, SPORT }
enum GuiaComposicion { TERCIOS, CRUZ, CINE_235, LIMPIO }

const C_BG_GLASS   := Color(0.06, 0.07, 0.08, 0.86)
const C_SURFACE    := Color(0.09, 0.10, 0.12, 0.90)
const C_BORDER     := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER      := Color(0.88, 0.68, 0.28, 0.94)
const C_CRIMSON    := Color(0.78, 0.28, 0.26, 0.95)
const C_GREEN      := Color(0.14, 0.85, 0.45, 0.95)
const C_TEXT       := Color(0.92, 0.94, 0.96, 0.95)
const C_TEXT_DIM   := Color(0.58, 0.62, 0.68, 0.88)

const FILTROS := ["NATURAL", "CINE AMBAR", "NOCTURNO", "DRAMA B&N", "VINTAGE"]
const LENTES  := [
	{"nombre": "24mm", "fov": 82.0},
	{"nombre": "35mm", "fov": 62.0},
	{"nombre": "50mm", "fov": 44.0},
	{"nombre": "85mm", "fov": 28.0},
]

# Referencias externas
var player: Node3D = null
var celular_ui: Node = null
var _prev_camera: Camera3D = null
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _prev_player_physics: bool = true
var _prev_player_input: bool = true
var _prev_input_vehiculo_process: bool = true
var _prev_modelo_visible: bool = true
var _prev_cabeza_visible: bool = true
var _modelo_forzado_visible: bool = false
var _hud_nodes_hidden: Array[Node] = []

# Nodos del Dron 3D
var _drone_body: Node3D = null
var _rotors: Array[Node3D] = []
var _gimbal_node: Node3D = null
var _drone_cam: Camera3D = null
var _chase_cam: Camera3D = null
var _spotlight: SpotLight3D = null
var _status_led_mat: StandardMaterial3D = null
var _audio_dron: AudioStreamPlayer3D = null

# SubViewport para grabación limpia sin HUD
var _rec_viewport: SubViewport = null
var _rec_cam: Camera3D = null
var _rec_filter_rect: ColorRect = null
var _grabador: DronGrabadorVideo = null

# Estado de vuelo
var modo_actual: ModoVuelo = ModoVuelo.LIBRE
var perfil_vel: PerfilVelocidad = PerfilVelocidad.CINE
var guia_actual: GuiaComposicion = GuiaComposicion.TERCIOS
var filtro_idx: int = 0
var lente_idx: int = 1
var vista_tercera_persona: bool = false
var luz_encendida: bool = false
var hud_oculto: bool = false
var calidad_1080p: bool = false

var _home_pos: Vector3 = Vector3.ZERO
var _velocity: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _target_yaw: float = 0.0
var _gimbal_pitch: float = -12.0
var _target_gimbal_pitch: float = -12.0
var _target_fov: float = 62.0
var _current_fov: float = 62.0
var _battery_pct: float = 100.0
var _hover_time: float = 0.0
var _media_creada: bool = false

# Target Lock / Órbita / Seguimiento
var _locked_node: Node3D = null
var _locked_point: Vector3 = Vector3.ZERO
var _has_target_lock: bool = false
var _orbit_angle: float = 0.0
var _orbit_radius: float = 12.5
var _orbit_height: float = 1.4
var _orbit_speed: float = 0.18
var _follow_dist: float = 11.0
var _follow_height: float = 2.2
var _follow_angle_offset: float = 0.32
var _follow_smooth_yaw: float = 0.0
var _follow_cine_t: float = 0.0
var _dronie_timer: float = 0.0

# Waypoints (Ruta Cinematográfica)
var _waypoints: Array[Dictionary] = []
var _ruta_activa: bool = false
var _ruta_t: float = 0.0
var _ruta_seg: int = 0

# Controles táctiles (Dual Joysticks)
var _joy_left_vec: Vector2 = Vector2.ZERO
var _joy_right_vec: Vector2 = Vector2.ZERO
var _joy_left_touch: int = -1
var _joy_right_touch: int = -1
var _mouse_dragging: bool = false
var _last_drag_pos: Vector2 = Vector2.ZERO

# UI / HUD
var _filter_layer: CanvasLayer = null
var _live_filter_rect: ColorRect = null
var _hud_layer: CanvasLayer = null
var _hud_root: Control = null
var _restore_hud_btn: Button = null
var _guide_ctrl: Control = null
var _lbl_alt: Label = null
var _lbl_vel: Label = null
var _lbl_dist: Label = null
var _lbl_bat: Label = null
var _lbl_rec: Label = null
var _rec_dot: ColorRect = null
var _btn_rec: Button = null
var _lbl_modo: Label = null
var _lbl_target: Label = null
var _lbl_waypoints: Label = null
var _toast_lbl: Label = null
var _toast_panel: PanelContainer = null
var _font: FontFile = null
var _top_bar_ctrl: Control = null
var _right_rail: Control = null
var _settings_drawer: PanelContainer = null
var _btn_ajustes: Button = null
var _btn_fijar: Button = null
var _btn_modo: Button = null
var _btn_lente: Button = null
var _btn_filtro: Button = null
var _btn_vel: Button = null
var _btn_guia: Button = null
var _btn_vista: Button = null
var _btn_luz: Button = null
var _joy_left_pad: Control = null
var _joy_right_pad: Control = null
var _joy_left_knob: Control = null
var _joy_right_knob: Control = null

func inicializar(p_player: Node3D, p_celular: Node, config: Dictionary = {}) -> void:
	player = p_player
	celular_ui = p_celular
	if config.has("modo"):
		modo_actual = int(config["modo"]) as ModoVuelo
	if config.has("filtro_idx"):
		filtro_idx = clampi(int(config["filtro_idx"]), 0, FILTROS.size() - 1)
	if config.has("lente_idx"):
		lente_idx = clampi(int(config["lente_idx"]), 0, LENTES.size() - 1)
		_target_fov = LENTES[lente_idx]["fov"]
		_current_fov = _target_fov
	if config.has("perfil_vel"):
		perfil_vel = int(config["perfil_vel"]) as PerfilVelocidad
	if config.has("calidad_1080p"):
		calidad_1080p = bool(config["calidad_1080p"])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.set_meta("dron_camara_activa", true)
	_font = load("res://recursos/fonts/Moderniz.otf") as FontFile
	_prev_mouse_mode = Input.mouse_mode

	var vp := get_viewport()
	if vp:
		_prev_camera = vp.get_camera_3d()

	# Posición de despegue sobre el jugador o cámara actual
	var spawn_origin := Vector3(0, 5, 0)
	if is_instance_valid(player):
		spawn_origin = player.global_position + Vector3(0, 4.2, 0)
		_yaw = player.global_rotation.y
	elif is_instance_valid(_prev_camera):
		spawn_origin = _prev_camera.global_position + Vector3(0, 2.0, 0)
		_yaw = _prev_camera.global_rotation.y

	_home_pos = spawn_origin
	global_position = spawn_origin
	_target_yaw = _yaw
	_target_gimbal_pitch = _gimbal_pitch

	_ocultar_huds_juego()
	_set_control_jugador_activo(false)
	_set_personaje_visible_para_dron(true)
	_construir_modelo_dron()
	_construir_audio_dron()
	_construir_grabador_y_subviewport()
	_construir_hud_dron()

	# Fijar jugador por defecto si estamos en modo ÓRBITA, SEGUIR o DRONIE
	if modo_actual in [ModoVuelo.ORBITA, ModoVuelo.SEGUIR, ModoVuelo.DRONIE] and is_instance_valid(player):
		_locked_node = player
		_has_target_lock = true
		_orbit_angle = _yaw

	if _drone_cam:
		_drone_cam.current = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_mostrar_toast("DRON DESPEGADO • MODO %s" % _nombre_modo(modo_actual))

func _ocultar_huds_juego() -> void:
	_hud_nodes_hidden.clear()
	var root := get_tree().root
	for child in root.get_children():
		if child == self or child == celular_ui:
			continue
		if child is CanvasLayer and child.visible:
			child.visible = false
			child.set_meta("_dron_prev_proc", child.is_processing())
			child.set_process(false)
			_hud_nodes_hidden.append(child)
	var cur := get_tree().current_scene
	if cur:
		for n in cur.find_children("*", "CanvasLayer", true, false):
			if n is CanvasLayer and n.visible and n != celular_ui and n.name != "DronHUDLayer" and n.name != "DronFilterLayer":
				n.visible = false
				n.set_meta("_dron_prev_proc", n.is_processing())
				n.set_process(false)
				_hud_nodes_hidden.append(n)
	if is_instance_valid(celular_ui) and celular_ui.has_node("OpenButton"):
		var ob := celular_ui.get_node("OpenButton")
		if ob:
			ob.visible = false
			if not _hud_nodes_hidden.has(ob):
				_hud_nodes_hidden.append(ob)

func _restaurar_huds_juego() -> void:
	var conduciendo := false
	if is_instance_valid(player):
		conduciendo = (player.get("_conduciendo") == true) or (player.get("conduciendo") == true)

	for item in _hud_nodes_hidden:
		if is_instance_valid(item):
			var nm := item.name.to_lower()
			# No restaurar a ciegas UIpie si está conduciendo, ni UIVehiculo si está a pie
			if conduciendo and nm.contains("uipie"):
				continue
			if not conduciendo and (nm.contains("uivehiculo") or nm.contains("ui_vehiculo") or nm.contains("vehiculoui")):
				continue
			if "visible" in item:
				item.set("visible", true)
			if item.has_meta("_dron_prev_proc"):
				item.set_process(bool(item.get_meta("_dron_prev_proc")))
				item.remove_meta("_dron_prev_proc")
			item.process_mode = Node.PROCESS_MODE_INHERIT
	_hud_nodes_hidden.clear()

	# Asegurar explícitamente que la UI correcta (UIpie o UIVehiculo) y el botón TABLETA queden activos
	if is_instance_valid(player):
		if not conduciendo:
			if player.has_method("mostrar_interfaz_pie"):
				player.call("mostrar_interfaz_pie")
			elif player.get("ui_pie") is CanvasLayer:
				var pie: CanvasLayer = player.get("ui_pie")
				pie.process_mode = Node.PROCESS_MODE_INHERIT
				pie.visible = true
		else:
			if player.has_method("ocultar_interfaz_pie"):
				player.call("ocultar_interfaz_pie")

	if conduciendo:
		var root := get_tree().root
		for n in root.find_children("*", "CanvasLayer", true, false):
			var nm := n.name.to_lower()
			if nm.contains("uivehiculo") or nm.contains("ui_vehiculo") or nm.contains("vehiculoui"):
				n.process_mode = Node.PROCESS_MODE_INHERIT
				n.visible = true

	if is_instance_valid(celular_ui) and celular_ui.has_node("OpenButton"):
		var ob := celular_ui.get_node("OpenButton")
		if ob and "visible" in ob:
			ob.set("visible", true)

func _activar_camara_dron() -> void:
	if is_instance_valid(_filter_layer):
		_filter_layer.visible = true
	if vista_tercera_persona and is_instance_valid(_chase_cam):
		_chase_cam.current = true
	elif is_instance_valid(_drone_cam):
		_drone_cam.current = true

func _activar_camara_juego() -> void:
	if is_instance_valid(_filter_layer):
		_filter_layer.visible = false
	var conduciendo := false
	var veh: Node = null
	if is_instance_valid(player):
		conduciendo = (player.get("_conduciendo") == true) or (player.get("conduciendo") == true)
		veh = player.get("_vehiculo_actual")

	if conduciendo and is_instance_valid(veh):
		if veh.has_method("activar_camara"):
			veh.call("activar_camara", 0)
			return
		for c in veh.find_children("*", "Camera3D", true, false):
			if c is Camera3D:
				(c as Camera3D).current = true
				return

	if is_instance_valid(player) and player.has_method("get_camara_activa"):
		var cam_p = player.call("get_camara_activa")
		if cam_p is Camera3D and is_instance_valid(cam_p):
			(cam_p as Camera3D).current = true
			return

	if is_instance_valid(_prev_camera):
		_prev_camera.current = true

func _set_personaje_visible_para_dron(visible_en_dron: bool) -> void:
	if not is_instance_valid(player):
		return
	var modelo = player.get("_modelo")
	var cabeza = player.get("_cabeza")
	if visible_en_dron:
		if not _modelo_forzado_visible:
			_prev_modelo_visible = modelo.visible if is_instance_valid(modelo) else true
			_prev_cabeza_visible = cabeza.visible if is_instance_valid(cabeza) else true
			_modelo_forzado_visible = true
		if is_instance_valid(modelo):
			modelo.visible = true
		if is_instance_valid(cabeza):
			cabeza.visible = true
	else:
		if _modelo_forzado_visible:
			if is_instance_valid(modelo):
				modelo.visible = _prev_modelo_visible
			if is_instance_valid(cabeza):
				cabeza.visible = _prev_cabeza_visible
			_modelo_forzado_visible = false

func _set_control_jugador_activo(activo: bool) -> void:
	if is_instance_valid(player):
		if not activo:
			if "velocity" in player and not (player.get("_conduciendo") == true):
				player.velocity = Vector3.ZERO
			player.set_meta("cinematic_active", true)
		else:
			player.remove_meta("cinematic_active")

	var iv = get_node_or_null("/root/InputVehiculo")
	if iv:
		if not activo:
			_prev_input_vehiculo_process = iv.is_processing()
			iv.set_process(false)
			if iv.has_method("_reset_inputs_instant"):
				iv.call("_reset_inputs_instant")
			else:
				iv.set("gas", 0.0)
				iv.set("freno", 0.0)
				iv.set("direccion", 0.0)
		else:
			iv.set_process(_prev_input_vehiculo_process)

# ══════════════════════════════════════════════════════════════════════════════
# CONSTRUCCIÓN PROCEDURAL DEL DRON 3D
# ══════════════════════════════════════════════════════════════════════════════

func _construir_modelo_dron() -> void:
	_drone_body = Node3D.new()
	_drone_body.name = "DroneBody"
	add_child(_drone_body)

	_gimbal_node = Node3D.new()
	_gimbal_node.name = "GimbalStabilized"
	_gimbal_node.position = Vector3(0.0, -0.086, -0.180)
	add_child(_gimbal_node)

	_status_led_mat = StandardMaterial3D.new()
	_status_led_mat.albedo_color = Color(0.14, 0.90, 0.45)
	_status_led_mat.emission_enabled = true
	_status_led_mat.emission = Color(0.14, 0.90, 0.45)
	_status_led_mat.emission_energy_multiplier = 3.2

	_rotors.clear()
	var modelo_cargado := false
	var dron_scene := load("res://modelos3d/inventario/dron_cine.glb") as PackedScene
	if dron_scene:
		var glb_root := dron_scene.instantiate() as Node3D
		if glb_root:
			var glb_gimbal := glb_root.find_child("Gimbal_Assembly", true, false) as Node3D
			if glb_gimbal:
				if glb_gimbal.get_parent():
					glb_gimbal.get_parent().remove_child(glb_gimbal)
				_gimbal_node.add_child(glb_gimbal)
				glb_gimbal.position = Vector3.ZERO
				glb_gimbal.rotation = Vector3.ZERO

			var glb_body := glb_root.find_child("DroneBody", true, false) as Node3D
			if glb_body:
				if glb_body.get_parent():
					glb_body.get_parent().remove_child(glb_body)
				_drone_body.add_child(glb_body)
				glb_body.position = Vector3.ZERO
				glb_body.rotation = Vector3.ZERO
				glb_root.queue_free()
			else:
				_drone_body.add_child(glb_root)

			var led_mi := _drone_body.find_child("Status_LED", true, false) as MeshInstance3D
			if led_mi:
				led_mi.material_override = _status_led_mat

			var blur_mat := StandardMaterial3D.new()
			blur_mat.albedo_color = Color(0.88, 0.68, 0.28, 0.08)
			blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

			# Orden alternado CW/CCW: indices pares (+1), indices impares (-1)
			for r_name in ["Rotor_FL", "Rotor_FR", "Rotor_RR", "Rotor_RL"]:
				var r_node := _drone_body.find_child(r_name, true, false) as Node3D
				if r_node:
					var disc := MeshInstance3D.new()
					var dm := CylinderMesh.new()
					dm.top_radius = 0.192
					dm.bottom_radius = 0.192
					dm.height = 0.002
					disc.mesh = dm
					disc.position = Vector3(0.0, 0.007, 0.0)
					disc.material_override = blur_mat
					r_node.add_child(disc)
					_rotors.append(r_node)

			modelo_cargado = _rotors.size() > 0

	if not modelo_cargado:
		var carbon_mat := StandardMaterial3D.new()
		carbon_mat.albedo_color = Color(0.11, 0.12, 0.14)
		carbon_mat.metallic = 0.65
		carbon_mat.roughness = 0.32
		var chassis := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.26, 0.11, 0.52)
		chassis.mesh = box
		chassis.material_override = carbon_mat
		_drone_body.add_child(chassis)

	_drone_cam = Camera3D.new()
	_drone_cam.name = "DronGimbalCamera"
	_drone_cam.fov = _current_fov
	_drone_cam.far = 2500.0
	_drone_cam.near = 0.08
	_drone_cam.cull_mask = _drone_cam.cull_mask & ~2
	_drone_cam.position = Vector3(0.0, -0.006, -0.085)
	_gimbal_node.add_child(_drone_cam)

	# Foco LED Nocturno
	_spotlight = SpotLight3D.new()
	_spotlight.light_color = Color(1.0, 0.94, 0.82)
	_spotlight.light_energy = 6.0
	_spotlight.spot_range = 95.0
	_spotlight.spot_angle = 36.0
	_spotlight.position = Vector3(0.0, 0.017, -0.055)
	_spotlight.visible = false
	_gimbal_node.add_child(_spotlight)

	# Camara en 3ra persona detras del dron
	_chase_cam = Camera3D.new()
	_chase_cam.name = "DronChaseCamera"
	_chase_cam.fov = 64.0
	_chase_cam.far = 2500.0
	_chase_cam.cull_mask = _chase_cam.cull_mask & ~2
	_chase_cam.position = Vector3(0.0, 0.42, 1.38)
	_chase_cam.rotation_degrees = Vector3(-13.0, 0.0, 0.0)
	add_child(_chase_cam)

func _construir_audio_dron() -> void:
	var stream := load("res://recursos/efectos/drone.mp3") as AudioStream
	if not stream:
		return
	if stream is AudioStreamMP3:
		var mp3_copy := (stream as AudioStreamMP3).duplicate() as AudioStreamMP3
		mp3_copy.loop = true
		stream = mp3_copy

	_audio_dron = AudioStreamPlayer3D.new()
	_audio_dron.name = "DronMotorAudio"
	_audio_dron.stream = stream
	_audio_dron.bus = &"Efectos" if AudioServer.get_bus_index(&"Efectos") != -1 else &"Master"
	_audio_dron.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_audio_dron.unit_size = 8.0
	_audio_dron.max_distance = 160.0
	_audio_dron.max_db = 0.0
	_audio_dron.volume_db = -22.0
	_audio_dron.pitch_scale = 0.86
	_audio_dron.finished.connect(func() -> void:
		if is_instance_valid(_audio_dron) and not _audio_dron.playing:
			_audio_dron.play()
	)
	add_child(_audio_dron)
	_audio_dron.play()

func _construir_grabador_y_subviewport() -> void:
	_grabador = DronGrabadorVideo.new()
	_grabador.name = "DronGrabadorVideo"
	add_child(_grabador)

	_rec_viewport = SubViewport.new()
	_rec_viewport.name = "DronRecViewport"
	_rec_viewport.size = Vector2i(1920, 1080) if calidad_1080p else Vector2i(1280, 720)
	_rec_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_rec_viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_rec_viewport.scaling_3d_scale = 1.0
	_rec_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_rec_viewport.world_3d = get_viewport().world_3d
	add_child(_rec_viewport)

	_rec_cam = Camera3D.new()
	_rec_cam.far = 2500.0
	_rec_cam.near = 0.15
	_rec_cam.fov = _current_fov
	_rec_cam.cull_mask = _rec_cam.cull_mask & ~2
	_rec_viewport.add_child(_rec_cam)

	var rec_cl := CanvasLayer.new()
	_rec_viewport.add_child(rec_cl)
	_rec_filter_rect = ColorRect.new()
	_rec_filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rec_filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rec_filter_rect.material = _crear_shader_filtro()
	_rec_filter_rect.visible = (filtro_idx > 0)
	rec_cl.add_child(_rec_filter_rect)

func _crear_shader_filtro() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform int filter_mode = 0;
uniform bool photo_enhance = false;

void fragment() {
	vec4 col = texture(screen_tex, SCREEN_UV);
	vec3 rgb = col.rgb;
	if (photo_enhance) {
		// Realce de nitidez (Unsharp Mask sutil)
		vec2 px = SCREEN_PIXEL_SIZE * 1.1;
		vec3 blur = (
			texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb +
			texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb +
			texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb +
			texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb
		) * 0.25;
		rgb = clamp(rgb + (rgb - blur) * 0.42, 0.0, 1.0);
		// Contraste y viveza cinematográfica equilibrada
		rgb = mix(vec3(0.5), rgb, 1.07);
		float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(vec3(lum), rgb, 1.08);
	}
	if (filter_mode == 1) {
		// CINE ÁMBAR
		rgb.r = min(1.0, rgb.r * 1.12 + 0.03);
		rgb.g = min(1.0, rgb.g * 1.02 + 0.01);
		rgb.b = rgb.b * 0.84;
		rgb = mix(vec3(0.5), rgb, 1.10);
	} else if (filter_mode == 2) {
		// NOCTURNO
		rgb = mix(vec3(0.5), rgb, 1.18);
		rgb.r *= 0.88;
		rgb.g *= 1.02;
		rgb.b = min(1.0, rgb.b * 1.18 + 0.02);
	} else if (filter_mode == 3) {
		// DRAMA B&N
		float l = dot(rgb, vec3(0.299, 0.587, 0.114));
		l = smoothstep(0.05, 0.95, l);
		rgb = vec3(l);
	} else if (filter_mode == 4) {
		// VINTAGE
		float l = dot(rgb, vec3(0.3, 0.59, 0.11));
		rgb = mix(vec3(l), rgb, 0.65);
		rgb.r = min(1.0, rgb.r * 1.10 + 0.04);
		rgb.g = min(1.0, rgb.g * 1.02 + 0.02);
		rgb.b *= 0.82;
	}
	if (photo_enhance) {
		// Viñeta óptica sutil de lente profesional
		float dist = distance(SCREEN_UV, vec2(0.5));
		float vig = smoothstep(0.88, 0.38, dist);
		rgb *= mix(0.84, 1.0, vig);
	}
	COLOR = vec4(clamp(rgb, 0.0, 1.0), 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("filter_mode", filtro_idx)
	mat.set_shader_parameter("photo_enhance", false)
	return mat

# ══════════════════════════════════════════════════════════════════════════════
# CONSTRUCCIÓN DEL HUD CINEMATOGRÁFICO (GLASSMORPHISM AUTOMOTRIZ)
# ══════════════════════════════════════════════════════════════════════════════

func _construir_hud_dron() -> void:
	_filter_layer = CanvasLayer.new()
	_filter_layer.name = "DronFilterLayer"
	_filter_layer.layer = 95
	add_child(_filter_layer)

	_live_filter_rect = ColorRect.new()
	_live_filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live_filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_filter_rect.material = _crear_shader_filtro()
	_live_filter_rect.visible = (filtro_idx > 0)
	_filter_layer.add_child(_live_filter_rect)

	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "DronHUDLayer"
	_hud_layer.layer = 100
	add_child(_hud_layer)

	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	# Guías de composición (Tercios / Cruz / 2.35:1)
	_guide_ctrl = Control.new()
	_guide_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guide_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_ctrl.draw.connect(_dibujar_guias_composicion)
	_hud_root.add_child(_guide_ctrl)

	# ── Acciones Superiores (Derecha, sin panel de telemetría) ──
	_top_bar_ctrl = Control.new()
	_top_bar_ctrl.anchor_left = 1.0; _top_bar_ctrl.anchor_right = 1.0
	_top_bar_ctrl.anchor_top = 0.015; _top_bar_ctrl.anchor_bottom = 0.015
	_top_bar_ctrl.offset_left = -410.0; _top_bar_ctrl.offset_right = -16.0
	_top_bar_ctrl.offset_bottom = 78.0
	_top_bar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_top_bar_ctrl)

	var top_layout := HBoxContainer.new()
	top_layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_layout.alignment = BoxContainer.ALIGNMENT_END
	top_layout.add_theme_constant_override("separation", 12)
	top_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_ctrl.add_child(top_layout)

	var actions_h := HBoxContainer.new()
	actions_h.add_theme_constant_override("separation", 12)
	top_layout.add_child(actions_h)

	var btn_hide := _crear_boton_hud("UI JUEGO", C_AMBER, func(): _toggle_hud_oculto(), 20, Vector2(185, 70), "res://recursos/iconos app/dron/ico_ui.svg", 48)
	actions_h.add_child(btn_hide)

	var btn_exit := _crear_boton_hud("ATERRIZAR", C_CRIMSON, func(): aterrizar(), 20, Vector2(195, 70), "res://recursos/iconos app/dron/ico_aterrizar.svg", 48)
	actions_h.add_child(btn_exit)

	# ── Rail Derecho Flotante (Botones Cuadrados Limpios sin doble marco) ──
	var rail_v := VBoxContainer.new()
	rail_v.anchor_left = 1.0; rail_v.anchor_right = 1.0
	rail_v.anchor_top = 0.105; rail_v.anchor_bottom = 0.105
	rail_v.offset_left = -152.0; rail_v.offset_right = -18.0
	rail_v.offset_top = 0.0; rail_v.offset_bottom = 510.0
	rail_v.add_theme_constant_override("separation", 10)
	_hud_root.add_child(rail_v)
	_right_rail = rail_v

	_btn_rec = _crear_boton_cuadrado_hud("GRABAR", C_CRIMSON, func(): _toggle_grabacion(), Vector2(134, 96), "res://recursos/iconos app/dron/ico_rec.svg", 56, 16)
	rail_v.add_child(_btn_rec)

	var btn_foto := _crear_boton_cuadrado_hud("FOTO", C_AMBER, func(): _tomar_foto(), Vector2(134, 96), "res://recursos/iconos app/dron/ico_foto.svg", 56, 16)
	rail_v.add_child(btn_foto)

	_btn_fijar = _crear_boton_cuadrado_hud("FIJAR", C_SURFACE, func(): _toggle_target_lock(), Vector2(134, 90), "res://recursos/iconos app/dron/ico_target.svg", 50, 15)
	rail_v.add_child(_btn_fijar)

	_btn_modo = _crear_boton_cuadrado_hud("LIBRE", C_SURFACE, func(): _ciclar_modo(), Vector2(134, 90), "res://recursos/iconos app/dron/ico_modo.svg", 50, 15)
	rail_v.add_child(_btn_modo)

	_btn_ajustes = _crear_boton_cuadrado_hud("MAS", C_SURFACE, func(): _toggle_settings_drawer(), Vector2(134, 90), "res://recursos/iconos app/dron/ico_lente.svg", 50, 15)
	rail_v.add_child(_btn_ajustes)

	# ── Panel Desplegable Limpio de Ajustes (Cuadrados 3x2) ──
	_settings_drawer = PanelContainer.new()
	_settings_drawer.anchor_left = 1.0; _settings_drawer.anchor_right = 1.0
	_settings_drawer.anchor_top = 0.105; _settings_drawer.anchor_bottom = 0.105
	_settings_drawer.offset_left = -636.0; _settings_drawer.offset_right = -170.0
	_settings_drawer.offset_top = 0.0; _settings_drawer.offset_bottom = 496.0
	_settings_drawer.add_theme_stylebox_override("panel", _estilo_vidrio(20, C_BORDER, 18))
	_settings_drawer.visible = false
	_hud_root.add_child(_settings_drawer)

	var d_vbox := VBoxContainer.new()
	d_vbox.add_theme_constant_override("separation", 14)
	_settings_drawer.add_child(d_vbox)

	var d_head := HBoxContainer.new()
	d_head.add_theme_constant_override("separation", 10)
	d_vbox.add_child(d_head)

	var d_bar := ColorRect.new()
	d_bar.custom_minimum_size = Vector2(4, 26)
	d_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d_bar.color = C_AMBER
	d_head.add_child(d_bar)

	var d_title := _crear_badge_telemetria("AJUSTES DE VUELO", C_TEXT)
	d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_head.add_child(d_title)

	var d_grid := GridContainer.new()
	d_grid.columns = 3
	d_grid.add_theme_constant_override("h_separation", 10)
	d_grid.add_theme_constant_override("v_separation", 10)
	d_vbox.add_child(d_grid)

	_btn_lente = _crear_boton_cuadrado_hud("35mm", C_SURFACE, func(): _ciclar_lente(), Vector2(136, 98), "res://recursos/iconos app/dron/ico_lente.svg", 54, 15)
	_btn_lente.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_grid.add_child(_btn_lente)

	_btn_filtro = _crear_boton_cuadrado_hud("NATURAL", C_SURFACE, func(): _ciclar_filtro(), Vector2(136, 98), "res://recursos/iconos app/dron/ico_filtro.svg", 54, 15)
	_btn_filtro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_grid.add_child(_btn_filtro)

	_btn_vel = _crear_boton_cuadrado_hud("CINE", C_SURFACE, func(): _ciclar_velocidad(), Vector2(136, 98), "res://recursos/iconos app/dron/ico_velocidad.svg", 54, 15)
	_btn_vel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_grid.add_child(_btn_vel)

	_btn_guia = _crear_boton_cuadrado_hud("TERCIOS", C_SURFACE, func(): _ciclar_guia(), Vector2(136, 98), "res://recursos/iconos app/dron/ico_guia.svg", 54, 15)
	_btn_guia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_grid.add_child(_btn_guia)

	_btn_vista = _crear_boton_cuadrado_hud("VISTA 1P", C_SURFACE, func(): _toggle_camara_vista(), Vector2(136, 98), "res://recursos/iconos app/dron/ico_camara.svg", 54, 15)
	_btn_vista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_grid.add_child(_btn_vista)

	_btn_luz = _crear_boton_cuadrado_hud("LUZ OFF", C_SURFACE, func(): _toggle_luz(), Vector2(136, 98), "res://recursos/iconos app/dron/ico_luz.svg", 54, 15)
	_btn_luz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_grid.add_child(_btn_luz)

	var btn_rth := _crear_boton_hud("REGRESAR (RTH)", C_AMBER, func(): _activar_rth(), 18, Vector2(0, 62), "res://recursos/iconos app/dron/ico_rth.svg", 44)
	d_vbox.add_child(btn_rth)

	# Ruta Cine
	var wp_h := HBoxContainer.new()
	wp_h.add_theme_constant_override("separation", 8)
	d_vbox.add_child(wp_h)
	_lbl_waypoints = _crear_badge_telemetria("RUTA 0/6", C_TEXT_DIM)
	_lbl_waypoints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wp_h.add_child(_lbl_waypoints)
	wp_h.add_child(_crear_boton_hud("+ PT", C_SURFACE, func(): _agregar_waypoint(), 17, Vector2(90, 52)))
	wp_h.add_child(_crear_boton_hud("▶", C_GREEN, func(): _iniciar_ruta_cine(), 19, Vector2(64, 52)))
	wp_h.add_child(_crear_boton_hud("🗑", C_CRIMSON, func(): _limpiar_waypoints(), 19, Vector2(60, 52)))

	_refrescar_etiquetas_hud()

	# ── Joysticks Táctiles Virtuales Simétricos (Estilo UIpie con JoystickShader) ──
	_joy_left_pad = _crear_joystick_visual("ALT / GIRO", true)
	_joy_right_pad = _crear_joystick_visual("MOVER", false)

	# Botón flotante grande para volver a UI del dron cuando se maneja el vehículo/jugador
	_restore_hud_btn = _crear_boton_hud("UI DRON", C_AMBER, func(): _toggle_hud_oculto(), 22, Vector2(230, 68), "res://recursos/iconos app/app_dron.svg", 44)
	_restore_hud_btn.anchor_left = 0.5; _restore_hud_btn.anchor_right = 0.5
	_restore_hud_btn.anchor_top = 0.0; _restore_hud_btn.anchor_bottom = 0.0
	_restore_hud_btn.offset_left = -110.0; _restore_hud_btn.offset_right = 110.0
	_restore_hud_btn.offset_top = 12.0; _restore_hud_btn.offset_bottom = 76.0
	_restore_hud_btn.visible = false
	_hud_layer.add_child(_restore_hud_btn)

	# Toast de notificaciones
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.32; _toast_panel.anchor_right = 0.68
	_toast_panel.anchor_top = 0.11; _toast_panel.anchor_bottom = 0.165
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _estilo_vidrio(12, C_AMBER, 6))
	_toast_panel.visible = false
	_hud_layer.add_child(_toast_panel)
	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font: _toast_lbl.add_theme_font_override("font", _font)
	_toast_lbl.add_theme_font_size_override("font_size", 16)
	_toast_lbl.add_theme_color_override("font_color", C_TEXT)
	_toast_panel.add_child(_toast_lbl)

func _crear_joystick_visual(titulo: String, es_izq: bool) -> Control:
	var pad := ColorRect.new()
	pad.name = "JoyIzq" if es_izq else "JoyDer"
	pad.color = Color.WHITE
	pad.custom_minimum_size = Vector2(400, 400)
	if es_izq:
		pad.anchor_left = 0.0; pad.anchor_right = 0.0
		pad.anchor_top = 1.0; pad.anchor_bottom = 1.0
		pad.offset_left = 34.0; pad.offset_right = 434.0
		pad.offset_top = -448.0; pad.offset_bottom = -48.0
	else:
		pad.anchor_left = 1.0; pad.anchor_right = 1.0
		pad.anchor_top = 1.0; pad.anchor_bottom = 1.0
		pad.offset_left = -434.0; pad.offset_right = -34.0
		pad.offset_top = -448.0; pad.offset_bottom = -48.0
	pad.mouse_filter = Control.MOUSE_FILTER_STOP

	var joy_sh := load("res://interfaz/hud/a_pie/JoystickShader.gdshader") as Shader
	if joy_sh:
		var mat := ShaderMaterial.new()
		mat.shader = joy_sh
		mat.set_shader_parameter("joy_position", Vector2(0.5, 0.5))
		mat.set_shader_parameter("limit_pulse", 0.0)
		mat.set_shader_parameter("run_mode", 0.0)
		pad.material = mat
	_hud_root.add_child(pad)

	var knob := Control.new()
	knob.visible = false
	pad.add_child(knob)
	if es_izq:
		_joy_left_knob = knob
	else:
		_joy_right_knob = knob

	# Iconos direccionales en los 4 puntos cardinales del joystick (56x56 px)
	var dir_icons := [
		["res://recursos/iconos app/dron/ico_joy_subir.svg" if es_izq else "res://recursos/iconos app/dron/ico_joy_adelante.svg", Vector2(0.5, 0.0), Vector2(-28, 16), Vector2(28, 72)],
		["res://recursos/iconos app/dron/ico_joy_bajar.svg" if es_izq else "res://recursos/iconos app/dron/ico_joy_atras.svg",    Vector2(0.5, 1.0), Vector2(-28, -72), Vector2(28, -16)],
		["res://recursos/iconos app/dron/ico_joy_girar_izq.svg" if es_izq else "res://recursos/iconos app/dron/ico_joy_izq.svg", Vector2(0.0, 0.5), Vector2(16, -28), Vector2(72, 28)],
		["res://recursos/iconos app/dron/ico_joy_girar_der.svg" if es_izq else "res://recursos/iconos app/dron/ico_joy_der.svg", Vector2(1.0, 0.5), Vector2(-72, -28), Vector2(-16, 28)],
	]
	for di in dir_icons:
		var tr := TextureRect.new()
		tr.texture = load(di[0]) as Texture2D
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.modulate = Color(1.0, 1.0, 1.0, 0.85)
		var anc: Vector2 = di[1]
		var o_min: Vector2 = di[2]
		var o_max: Vector2 = di[3]
		tr.anchor_left = anc.x; tr.anchor_right = anc.x
		tr.anchor_top = anc.y; tr.anchor_bottom = anc.y
		tr.offset_left = o_min.x; tr.offset_top = o_min.y
		tr.offset_right = o_max.x; tr.offset_bottom = o_max.y
		pad.add_child(tr)

	var lbl_pill := PanelContainer.new()
	lbl_pill.anchor_left = 0.5; lbl_pill.anchor_right = 0.5
	lbl_pill.anchor_top = 1.0; lbl_pill.anchor_bottom = 1.0
	lbl_pill.offset_left = -95.0; lbl_pill.offset_right = 95.0
	lbl_pill.offset_top = 4.0; lbl_pill.offset_bottom = 40.0
	lbl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_pill.add_theme_stylebox_override("panel", _estilo_vidrio(10, C_AMBER, 4))
	pad.add_child(lbl_pill)

	var lbl := Label.new()
	lbl.text = titulo
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font: lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", C_TEXT)
	lbl_pill.add_child(lbl)

	pad.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventScreenTouch:
			if ev.pressed:
				if es_izq: _joy_left_touch = ev.index
				else: _joy_right_touch = ev.index
				_actualizar_joy_vec(pad, ev.position, es_izq)
			else:
				if es_izq and ev.index == _joy_left_touch:
					_joy_left_touch = -1; _joy_left_vec = Vector2.ZERO
					_actualizar_joy_knob(pad, knob, Vector2.ZERO)
				elif not es_izq and ev.index == _joy_right_touch:
					_joy_right_touch = -1; _joy_right_vec = Vector2.ZERO
					_actualizar_joy_knob(pad, knob, Vector2.ZERO)
		elif ev is InputEventScreenDrag:
			if (es_izq and ev.index == _joy_left_touch) or (not es_izq and ev.index == _joy_right_touch):
				_actualizar_joy_vec(pad, ev.position, es_izq)
		elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_actualizar_joy_vec(pad, ev.position, es_izq)
			else:
				if es_izq: _joy_left_vec = Vector2.ZERO
				else: _joy_right_vec = Vector2.ZERO
				_actualizar_joy_knob(pad, knob, Vector2.ZERO)
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_actualizar_joy_vec(pad, ev.position, es_izq)
	)
	return pad

func _actualizar_joy_knob(pad: Control, _knob: Control, vec: Vector2) -> void:
	if not is_instance_valid(pad):
		return
	if pad.material is ShaderMaterial:
		var mat := pad.material as ShaderMaterial
		var joy_pos := (vec * 0.325) + Vector2(0.5, 0.5)
		var mag := vec.length()
		var pulse := clampf((mag - 0.85) / 0.15, 0.0, 1.0)
		var boost := 0.75 if (mag >= 0.92 and perfil_vel == PerfilVelocidad.SPORT) else 0.0
		mat.set_shader_parameter("joy_position", joy_pos)
		mat.set_shader_parameter("limit_pulse", pulse)
		mat.set_shader_parameter("run_mode", boost)

func _suavizar_curva_joystick(vec: Vector2) -> Vector2:
	var mag := vec.length()
	if mag < 0.08:
		return Vector2.ZERO
	var norm_mag := clampf((mag - 0.08) / 0.92, 0.0, 1.0)
	var curved := pow(norm_mag, 1.65)
	return vec.normalized() * curved

func _actualizar_joy_vec(pad: Control, local_pos: Vector2, es_izq: bool) -> void:
	var center := pad.size * 0.5
	var rad := maxf(20.0, minf(pad.size.x, pad.size.y) * 0.325)
	var v := (local_pos - center) / rad
	if v.length() > 1.0:
		v = v.normalized()
	var v_suave := _suavizar_curva_joystick(v)
	if es_izq:
		_joy_left_vec = v_suave
		_actualizar_joy_knob(pad, _joy_left_knob, v)
	else:
		_joy_right_vec = v_suave
		_actualizar_joy_knob(pad, _joy_right_knob, v)

func _dibujar_guias_composicion() -> void:
	var sz := _guide_ctrl.size
	if sz.x <= 0 or sz.y <= 0:
		return
	var line_col := Color(0.92, 0.94, 0.96, 0.24)
	match guia_actual:
		GuiaComposicion.TERCIOS:
			_guide_ctrl.draw_line(Vector2(sz.x / 3.0, 0), Vector2(sz.x / 3.0, sz.y), line_col, 1.0)
			_guide_ctrl.draw_line(Vector2(sz.x * 2.0 / 3.0, 0), Vector2(sz.x * 2.0 / 3.0, sz.y), line_col, 1.0)
			_guide_ctrl.draw_line(Vector2(0, sz.y / 3.0), Vector2(sz.x, sz.y / 3.0), line_col, 1.0)
			_guide_ctrl.draw_line(Vector2(0, sz.y * 2.0 / 3.0), Vector2(sz.x, sz.y * 2.0 / 3.0), line_col, 1.0)
		GuiaComposicion.CRUZ:
			var c := sz * 0.5
			_guide_ctrl.draw_line(c - Vector2(28, 0), c + Vector2(28, 0), C_AMBER, 2.0)
			_guide_ctrl.draw_line(c - Vector2(0, 28), c + Vector2(0, 28), C_AMBER, 2.0)
		GuiaComposicion.CINE_235:
			var target_h := sz.x / 2.35
			if target_h < sz.y:
				var bar_h := (sz.y - target_h) * 0.5
				_guide_ctrl.draw_rect(Rect2(0, 0, sz.x, bar_h), Color(0, 0, 0, 0.92))
				_guide_ctrl.draw_rect(Rect2(0, sz.y - bar_h, sz.x, bar_h), Color(0, 0, 0, 0.92))

# ══════════════════════════════════════════════════════════════════════════════
# BUCLE DE VUELO Y FÍSICA DEL DRON
# ══════════════════════════════════════════════════════════════════════════════

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H:
			_toggle_hud_oculto()
			get_viewport().set_input_as_handled()
			return
		if hud_oculto:
			return
		match event.keycode:
			KEY_ESCAPE:
				aterrizar()
				get_viewport().set_input_as_handled()
			KEY_R:
				_toggle_grabacion()
				get_viewport().set_input_as_handled()
			KEY_F:
				_tomar_foto()
				get_viewport().set_input_as_handled()
			KEY_L:
				_toggle_luz()
				get_viewport().set_input_as_handled()

	if hud_oculto:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and not _click_en_ui(event.position)):
			_mouse_dragging = event.pressed
			_last_drag_pos = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_target_fov = clampf(_target_fov - 4.0, 20.0, 100.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_target_fov = clampf(_target_fov + 4.0, 20.0, 100.0)
	elif event is InputEventMouseMotion and _mouse_dragging:
		var rel: Vector2 = event.position - _last_drag_pos
		_last_drag_pos = event.position
		_target_yaw -= rel.x * 0.0028
		_target_gimbal_pitch = clampf(_target_gimbal_pitch - rel.y * 0.12, -89.0, 25.0)

func _click_en_ui(pos: Vector2) -> bool:
	for ctrl in [_top_bar_ctrl, _right_rail, _joy_left_pad, _joy_right_pad]:
		if is_instance_valid(ctrl) and ctrl.visible and ctrl.get_global_rect().has_point(pos):
			return true
	if is_instance_valid(_settings_drawer) and _settings_drawer.visible and _settings_drawer.get_global_rect().has_point(pos):
		return true
	return false

func _physics_process(delta: float) -> void:
	# Movimiento sincronizado con el tick de física (elimina micro-tirones al seguir vehículos RigidBody3D)
	match modo_actual:
		ModoVuelo.LIBRE:
			_procesar_vuelo_libre(delta)
		ModoVuelo.ORBITA:
			_procesar_vuelo_orbita(delta)
		ModoVuelo.SEGUIR:
			_procesar_vuelo_seguir(delta)
		ModoVuelo.DRONIE:
			_procesar_vuelo_dronie(delta)
		ModoVuelo.CENITAL:
			_target_gimbal_pitch = -88.0
			_procesar_vuelo_libre(delta)
		ModoVuelo.RUTA:
			_procesar_ruta_cine(delta)
		ModoVuelo.RTH:
			_procesar_rth(delta)

	# Gimbal y Target Lock sincronizados y sedosos (sin giros bruscos)
	if is_instance_valid(_gimbal_node):
		if _has_target_lock and modo_actual != ModoVuelo.CENITAL:
			var tpos := _obtener_target_pos()
			var dir_vec := (tpos - _gimbal_node.global_position).normalized()
			if dir_vec.length_squared() > 0.001:
				var desired_yaw := atan2(-dir_vec.x, -dir_vec.z)
				var desired_pitch := rad_to_deg(asin(clampf(dir_vec.y, -0.99, 0.99)))
				var k_lock := 1.0 - exp(-6.5 * delta)
				_yaw = lerp_angle(_yaw, desired_yaw, k_lock)
				_gimbal_pitch = lerpf(_gimbal_pitch, desired_pitch, k_lock)
				_target_yaw = _yaw
				_target_gimbal_pitch = _gimbal_pitch
		else:
			var k_manual := 1.0 - exp(-9.0 * delta)
			_yaw = lerp_angle(_yaw, _target_yaw, k_manual)
			_gimbal_pitch = lerpf(_gimbal_pitch, _target_gimbal_pitch, k_manual)
		_gimbal_node.rotation_degrees.x = _gimbal_pitch

	rotation.y = _yaw

func _process(delta: float) -> void:
	_hover_time += delta
	_battery_pct = maxf(0.0, _battery_pct - delta * 0.18)

	# Animación de rotores e inclinación sutil del chasis 3D
	var rpm := 28.0 + _velocity.length() * 1.4
	for i in range(_rotors.size()):
		var dir := 1.0 if (i % 2 == 0) else -1.0
		_rotors[i].rotate_y(rpm * dir * delta)

	# Audio dinámico de motores brushless según carga, ascenso y perfil de velocidad
	if is_instance_valid(_audio_dron):
		var speed_norm := clampf(_velocity.length() / 22.0, 0.0, 1.0)
		var climb_load := clampf(_velocity.y / 8.0, -0.10, 0.26)
		var yaw_load := clampf(absf(angle_difference(_yaw, _target_yaw)) * 0.35, 0.0, 0.14)
		var motor_load := clampf(speed_norm * 0.72 + climb_load + yaw_load, -0.08, 1.0)
		var base_pitch := 0.96 if perfil_vel == PerfilVelocidad.CINE else (1.00 if perfil_vel == PerfilVelocidad.NORMAL else 1.04)
		var target_pitch := clampf(base_pitch + motor_load * 0.24, 0.88, 1.30)
		var hover_db := -6.5 if vista_tercera_persona else -9.5
		var target_db := hover_db + clampf(motor_load, 0.0, 1.0) * 4.2
		_audio_dron.pitch_scale = lerpf(_audio_dron.pitch_scale, target_pitch, 1.0 - exp(-6.0 * delta))
		_audio_dron.volume_db = lerpf(_audio_dron.volume_db, target_db, 1.0 - exp(-5.0 * delta))

	if is_instance_valid(_drone_body):
		var local_vel := global_transform.basis.inverse() * _velocity
		var tilt_x := clampf(-local_vel.z * 0.010, -0.18, 0.18)
		var tilt_z := clampf(local_vel.x * 0.010, -0.18, 0.18)
		_drone_body.rotation.x = lerpf(_drone_body.rotation.x, tilt_x, 1.0 - exp(-5.0 * delta))
		_drone_body.rotation.z = lerpf(_drone_body.rotation.z, tilt_z, 1.0 - exp(-5.0 * delta))
		_drone_body.position.y = sin(_hover_time * 2.6) * 0.025

	# FOV suave y mantener cámara del dron fija
	_current_fov = lerpf(_current_fov, _target_fov, 1.0 - exp(-7.0 * delta))
	if is_instance_valid(_drone_cam):
		_drone_cam.fov = _current_fov
	var cam_dron_obj := _chase_cam if (vista_tercera_persona and is_instance_valid(_chase_cam)) else _drone_cam
	if is_instance_valid(cam_dron_obj) and not cam_dron_obj.current:
		cam_dron_obj.current = true

	# Sincronizar SubViewport de grabación y procesar frame
	if is_instance_valid(_grabador) and _grabador.esta_grabando and is_instance_valid(_rec_viewport) and is_instance_valid(_rec_cam):
		var active_cam := _chase_cam if (vista_tercera_persona and is_instance_valid(_chase_cam)) else _drone_cam
		if is_instance_valid(active_cam):
			_rec_cam.global_transform = active_cam.global_transform
			_rec_cam.fov = active_cam.fov
		_rec_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		_grabador.procesar_frame(delta, _rec_viewport)
	elif is_instance_valid(_rec_viewport):
		_rec_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

	_actualizar_telemetria_hud()

func _obtener_vel_max() -> float:
	match perfil_vel:
		PerfilVelocidad.CINE: return 9.5
		PerfilVelocidad.NORMAL: return 17.0
		PerfilVelocidad.SPORT: return 30.0
	return 14.0

func _procesar_vuelo_libre(delta: float) -> void:
	if hud_oculto:
		_velocity = _velocity.lerp(Vector3.ZERO, delta * 4.0)
		global_position += _velocity * delta
		return
	var move_h := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move_h.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move_h.y += 1.0
	if Input.is_key_pressed(KEY_A): move_h.x -= 1.0
	if Input.is_key_pressed(KEY_D): move_h.x += 1.0
	move_h += _joy_right_vec
	if move_h.length() > 1.0: move_h = move_h.normalized()

	var vert := 0.0
	if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E): vert += 1.0
	if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_CTRL): vert -= 1.0
	vert -= _joy_left_vec.y

	var yaw_in := 0.0
	if Input.is_key_pressed(KEY_LEFT): yaw_in += 1.0
	if Input.is_key_pressed(KEY_RIGHT): yaw_in -= 1.0
	yaw_in -= _joy_left_vec.x
	_target_yaw += yaw_in * 1.05 * delta

	var vmax := _obtener_vel_max()
	var basis_y := Basis(Vector3.UP, _yaw)
	var wish := (basis_y * Vector3(move_h.x, 0.0, move_h.y)) * vmax + Vector3(0.0, vert * vmax * 0.55, 0.0)
	var smooth := 2.6 if perfil_vel == PerfilVelocidad.CINE else 4.5
	_velocity = _velocity.lerp(wish, delta * smooth)
	global_position += _velocity * delta
	global_position.y = clampf(global_position.y, 1.5, 450.0)

func _procesar_vuelo_orbita(delta: float) -> void:
	if not hud_oculto:
		# Radio (espiral acercar/alejar), altura (rasante a aérea) y velocidad/sentido de giro en vivo
		var rad_in := _joy_right_vec.y
		if Input.is_key_pressed(KEY_W): rad_in -= 1.0
		if Input.is_key_pressed(KEY_S): rad_in += 1.0
		_orbit_radius = clampf(_orbit_radius + rad_in * 10.0 * delta, 4.5, 65.0)

		var spd_in := _joy_right_vec.x
		if Input.is_key_pressed(KEY_D): spd_in += 1.0
		if Input.is_key_pressed(KEY_A): spd_in -= 1.0
		if absf(spd_in) > 0.08:
			_orbit_speed = clampf(_orbit_speed + spd_in * 0.45 * delta, -0.65, 0.65)

		var h_in := -_joy_left_vec.y
		if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E): h_in += 1.0
		if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q): h_in -= 1.0
		_orbit_height = clampf(_orbit_height + h_in * 5.0 * delta, 0.4, 24.0)

	var center := _obtener_target_pos()
	_orbit_angle += _orbit_speed * delta
	# Onda suave tipo grúa cinematográfica sin elevar demasiado el plano
	var cine_wave := sin(_orbit_angle * 0.5) * 0.55
	var desired_h := maxf(0.4, _orbit_height + cine_wave)
	var desired := center + Vector3(cos(_orbit_angle) * _orbit_radius, desired_h, sin(_orbit_angle) * _orbit_radius)
	var prev := global_position
	global_position = global_position.lerp(desired, clampf(delta * 8.0, 0.0, 1.0))
	_velocity = (global_position - prev) / maxf(0.001, delta)
	_has_target_lock = true

func _procesar_vuelo_seguir(delta: float) -> void:
	_follow_cine_t += delta
	if not hud_oculto:
		# Permitir ajustar altura, distancia y ángulo de seguimiento suavemente con joysticks o teclado
		var vert_adj := -_joy_left_vec.y
		if Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E): vert_adj += 1.0
		if Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_Q): vert_adj -= 1.0
		_follow_height = clampf(_follow_height + vert_adj * 6.0 * delta, 0.8, 18.0)
		_follow_angle_offset += -_joy_left_vec.x * 1.4 * delta
		_follow_dist = clampf(_follow_dist + _joy_right_vec.y * 10.0 * delta, 4.5, 32.0)

	var target := _obtener_target_pos()
	var target_node := _obtener_target_node()
	var conduciendo_ahora: bool = is_instance_valid(player) and ((player.get("_conduciendo") == true) or (player.get("conduciendo") == true))

	if not conduciendo_ahora:
		# A pie: seguimiento calmado detrás del jugador, sin girar bruscamente cuando el personaje da la vuelta
		var dist_pie := clampf(_follow_dist * 0.55, 3.8, 12.0)
		var h_pie := clampf(_follow_height * 0.85, 1.0, 8.0)
		var ang_pie := _follow_smooth_yaw + _follow_angle_offset * 0.35
		var desired_pie := target + Vector3(sin(ang_pie) * dist_pie, h_pie, cos(ang_pie) * dist_pie)
		var prev_p := global_position
		global_position = global_position.lerp(desired_pie, 1.0 - exp(-5.0 * delta))
		_velocity = (global_position - prev_p) / maxf(0.001, delta)
		_has_target_lock = true
		return

	var target_yaw := target_node.global_rotation.y if is_instance_valid(target_node) else _yaw

	# Seguimiento suave de rumbo: en curvas el dron barre el plano por fuera en vez de ir rígido
	_follow_smooth_yaw = lerp_angle(_follow_smooth_yaw, target_yaw, 1.0 - exp(-1.8 * delta))

	# Deriva orgánica sutil (ángulo 3/4 + leve vaivén de altura)
	var drift_ang := sin(_follow_cine_t * 0.38) * 0.12
	var drift_h := sin(_follow_cine_t * 0.55) * 0.22

	# Respiración dinámica según velocidad del vehículo
	var target_spd := 0.0
	if is_instance_valid(target_node) and "linear_velocity" in target_node:
		target_spd = (target_node.get("linear_velocity") as Vector3).length()
	var speed_pull := clampf(target_spd * 0.10, 0.0, 2.8)

	var ang := _follow_smooth_yaw + _follow_angle_offset + drift_ang
	var dist_dyn := _follow_dist + speed_pull
	var h_dyn := maxf(0.8, _follow_height + drift_h - speed_pull * 0.10)

	var desired := target + Vector3(sin(ang) * dist_dyn, h_dyn, cos(ang) * dist_dyn)
	var prev := global_position
	global_position = global_position.lerp(desired, 1.0 - exp(-9.0 * delta))
	_velocity = (global_position - prev) / maxf(0.001, delta)
	_has_target_lock = true

func _procesar_vuelo_dronie(delta: float) -> void:
	_dronie_timer += delta
	var target := _obtener_target_pos()
	var back_dir := (global_position - target)
	back_dir.y = 0.0
	if back_dir.length_squared() < 0.1:
		back_dir = Vector3(0, 0, 1)
	back_dir = back_dir.normalized()
	var wish := back_dir * 9.0 + Vector3(0, 4.5, 0)
	_velocity = _velocity.lerp(wish, delta * 2.5)
	global_position += _velocity * delta
	if _dronie_timer > 12.0:
		modo_actual = ModoVuelo.LIBRE
		_mostrar_toast("DRONIE COMPLETADO")

func _procesar_ruta_cine(delta: float) -> void:
	if not _ruta_activa or _waypoints.size() < 2:
		modo_actual = ModoVuelo.LIBRE
		return
	_ruta_t += delta * 0.25
	if _ruta_t >= 1.0:
		_ruta_t = 0.0
		_ruta_seg += 1
		if _ruta_seg >= _waypoints.size() - 1:
			_ruta_activa = false
			modo_actual = ModoVuelo.LIBRE
			_mostrar_toast("RUTA CINEMATOGRAFICA FINALIZADA")
			return
	var a := _waypoints[_ruta_seg]
	var b := _waypoints[_ruta_seg + 1]
	var s := smoothstep(0.0, 1.0, _ruta_t)
	var prev := global_position
	global_position = a["pos"].lerp(b["pos"], s)
	_yaw = lerp_angle(a["yaw"], b["yaw"], s)
	_gimbal_pitch = lerpf(a["pitch"], b["pitch"], s)
	_target_fov = lerpf(a["fov"], b["fov"], s)
	_velocity = (global_position - prev) / maxf(0.001, delta)

func _procesar_rth(delta: float) -> void:
	var target := _home_pos + Vector3(0, 2.0, 0)
	var dist := global_position.distance_to(target)
	if dist < 2.2:
		aterrizar()
		return
	var dir := (target - global_position).normalized()
	_velocity = _velocity.lerp(dir * 22.0, delta * 4.0)
	global_position += _velocity * delta

func _obtener_target_node() -> Node3D:
	if is_instance_valid(_locked_node):
		return _locked_node
	if is_instance_valid(player):
		if player.get("_conduciendo") == true:
			var veh = player.get("_vehiculo_actual")
			if veh is Node3D and is_instance_valid(veh):
				return veh
		return player
	return null

func _obtener_target_pos() -> Vector3:
	if is_instance_valid(_locked_node):
		return _locked_node.global_position + Vector3(0, 1.2, 0)
	if _has_target_lock and not is_instance_valid(_locked_node):
		return _locked_point
	var tn := _obtener_target_node()
	if is_instance_valid(tn):
		return tn.global_position + Vector3(0, 1.2, 0)
	return _home_pos

# ══════════════════════════════════════════════════════════════════════════════
# ACCIONES DE CÁMARA, GRABACIÓN Y MODOS
# ══════════════════════════════════════════════════════════════════════════════

func _toggle_grabacion() -> void:
	if not is_instance_valid(_grabador):
		return
	if _grabador.esta_grabando:
		var info := _grabador.detener_grabacion()
		_media_creada = true
		_set_btn_cuadrado_texto(_btn_rec, "GRABAR")
		if _rec_dot: _rec_dot.visible = false
		if _lbl_rec:
			_lbl_rec.text = "GUARDADO"
			_lbl_rec.add_theme_color_override("font_color", C_GREEN)
		_mostrar_toast("VIDEO GUARDADO (%s s • %d FPS)" % [str(info.get("duration_sec", 0)), int(info.get("fps", 24))])
	else:
		var w := 1920 if calidad_1080p else 1280
		var h := 1080 if calidad_1080p else 720
		_grabador.iniciar_grabacion(24, w, h, {
			"mode": _nombre_modo(modo_actual),
			"filter": FILTROS[filtro_idx],
		})
		_set_btn_cuadrado_texto(_btn_rec, "DETENER")
		if _rec_dot: _rec_dot.visible = true
		_mostrar_toast("GRABANDO VIDEO %dp..." % h)

var _tomando_foto: bool = false

func _tomar_foto() -> void:
	if _tomando_foto or not is_instance_valid(_grabador):
		return
	_tomando_foto = true

	var info: Dictionary = {}
	var vp := get_viewport()

	# Activar temporalmente sombras suaves del sol e iluminación cinematográfica (ACES + contraste)
	var sol_light: DirectionalLight3D = null
	var prev_sol_shadow: bool = false
	var prev_sol_dist: float = 100.0
	var world_env: WorldEnvironment = null
	var prev_tonemap: Environment.ToneMapper = Environment.TONE_MAPPER_LINEAR
	var prev_adj_en: bool = false
	var prev_adj_con: float = 1.0
	var prev_adj_sat: float = 1.0
	var root_search := get_tree().root
	if root_search:
		for l in root_search.find_children("*", "DirectionalLight3D", true, false):
			if l is DirectionalLight3D:
				sol_light = l as DirectionalLight3D
				prev_sol_shadow = sol_light.shadow_enabled
				prev_sol_dist = sol_light.directional_shadow_max_distance
				sol_light.shadow_enabled = true
				sol_light.directional_shadow_max_distance = maxf(prev_sol_dist, 160.0)
				break
		for we in root_search.find_children("*", "WorldEnvironment", true, false):
			if we is WorldEnvironment and (we as WorldEnvironment).environment:
				world_env = we as WorldEnvironment
				var env := world_env.environment
				prev_tonemap = env.tonemap_mode
				prev_adj_en = env.adjustment_enabled
				prev_adj_con = env.adjustment_contrast
				prev_adj_sat = env.adjustment_saturation
				env.tonemap_mode = Environment.TONE_MAPPER_ACES
				break

	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)

	if not hud_oculto and vp:
		var prev_hud_vis := _hud_layer.visible if is_instance_valid(_hud_layer) else true
		var prev_scale := vp.scaling_3d_scale
		var prev_scale_mode := vp.scaling_3d_mode
		var prev_fxaa := vp.screen_space_aa
		var prev_lod := vp.mesh_lod_threshold
		if is_instance_valid(_hud_layer):
			_hud_layer.visible = false
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = 1.5
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.mesh_lod_threshold = 0.0
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		info = _grabador.capturar_foto(vp, {
			"mode": _nombre_modo(modo_actual),
			"filter": FILTROS[filtro_idx],
		})
		vp.scaling_3d_scale = prev_scale
		vp.scaling_3d_mode = prev_scale_mode
		vp.screen_space_aa = prev_fxaa
		vp.mesh_lod_threshold = prev_lod
		if is_instance_valid(_hud_layer):
			_hud_layer.visible = prev_hud_vis
	elif is_instance_valid(_rec_viewport) and is_instance_valid(_rec_cam):
		var active_cam := _chase_cam if (vista_tercera_persona and is_instance_valid(_chase_cam)) else _drone_cam
		if is_instance_valid(active_cam):
			_rec_cam.global_transform = active_cam.global_transform
			_rec_cam.fov = active_cam.fov
		_rec_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		info = _grabador.capturar_foto(_rec_viewport, {
			"mode": _nombre_modo(modo_actual),
			"filter": FILTROS[filtro_idx],
		})

	if is_instance_valid(sol_light):
		sol_light.shadow_enabled = prev_sol_shadow
		sol_light.directional_shadow_max_distance = prev_sol_dist
	if is_instance_valid(world_env) and world_env.environment:
		var env := world_env.environment
		env.tonemap_mode = prev_tonemap
		env.adjustment_enabled = prev_adj_en
		env.adjustment_contrast = prev_adj_con
		env.adjustment_saturation = prev_adj_sat
	var sm = get_node_or_null("/root/SettingsManager")
	if sm and sm.has_method("aplicar_ajustes_graficos"):
		sm.call("aplicar_ajustes_graficos")

	_efectuar_flash_obturador()
	if not info.is_empty():
		_media_creada = true
		_mostrar_toast("FOTO %dx%d GUARDADA" % [int(info.get("width", 1920)), int(info.get("height", 1080))])
	_tomando_foto = false

func _efectuar_flash_obturador() -> void:
	if not is_instance_valid(_hud_layer):
		return
	var flash := ColorRect.new()
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(1.0, 1.0, 1.0, 0.55)
	_hud_layer.add_child(flash)
	var tw := create_tween()
	tw.tween_property(flash, "color:a", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(flash): flash.queue_free()
	)

func _ciclar_modo() -> void:
	var next := (int(modo_actual) + 1) % 5 # LIBRE..CENITAL
	modo_actual = next as ModoVuelo
	_dronie_timer = 0.0
	if modo_actual in [ModoVuelo.ORBITA, ModoVuelo.SEGUIR, ModoVuelo.DRONIE] and not _has_target_lock and is_instance_valid(player):
		_locked_node = player
		_has_target_lock = true
		_orbit_angle = _yaw
	_mostrar_toast("MODO: " + _nombre_modo(modo_actual))
	_refrescar_etiquetas_hud()

func _toggle_target_lock() -> void:
	if _has_target_lock:
		_has_target_lock = false
		_locked_node = null
		_mostrar_toast("OBJETIVO LIBERADO")
		_refrescar_etiquetas_hud()
		return
	# Raycast desde cámara
	var cam := _drone_cam
	if is_instance_valid(cam):
		var space := get_world_3d().direct_space_state
		var origin := cam.global_position
		var end := origin - cam.global_transform.basis.z * 250.0
		var query := PhysicsRayQueryParameters3D.create(origin, end)
		var res := space.intersect_ray(query)
		if not res.is_empty():
			var col = res.get("collider")
			if col is Node3D:
				_locked_node = col
			_locked_point = res.get("position", origin)
			_has_target_lock = true
			_mostrar_toast("OBJETIVO FIJADO")
			_refrescar_etiquetas_hud()
			return
	if is_instance_valid(player):
		_locked_node = player
		_has_target_lock = true
		_mostrar_toast("FIJADO AL JUGADOR")
		_refrescar_etiquetas_hud()

func _activar_rth() -> void:
	modo_actual = ModoVuelo.RTH
	_has_target_lock = false
	_mostrar_toast("RTH: REGRESANDO A CASA...")
	_refrescar_etiquetas_hud()

func _ciclar_lente() -> void:
	lente_idx = (lente_idx + 1) % LENTES.size()
	_target_fov = float(LENTES[lente_idx]["fov"])
	_mostrar_toast("LENTE: " + str(LENTES[lente_idx]["nombre"]))
	_refrescar_etiquetas_hud()

func _ciclar_filtro() -> void:
	filtro_idx = (filtro_idx + 1) % FILTROS.size()
	if is_instance_valid(_live_filter_rect):
		_live_filter_rect.visible = (filtro_idx > 0)
		if _live_filter_rect.material is ShaderMaterial:
			(_live_filter_rect.material as ShaderMaterial).set_shader_parameter("filter_mode", filtro_idx)
	if is_instance_valid(_rec_filter_rect):
		_rec_filter_rect.visible = (filtro_idx > 0)
		if _rec_filter_rect.material is ShaderMaterial:
			(_rec_filter_rect.material as ShaderMaterial).set_shader_parameter("filter_mode", filtro_idx)
	_mostrar_toast("FILTRO: " + FILTROS[filtro_idx])
	_refrescar_etiquetas_hud()

func _ciclar_velocidad() -> void:
	perfil_vel = ((int(perfil_vel) + 1) % 3) as PerfilVelocidad
	var nombres: Array[String] = ["CINE", "NORMAL", "SPORT"]
	_mostrar_toast("VELOCIDAD: " + nombres[int(perfil_vel)])
	_refrescar_etiquetas_hud()

func _ciclar_guia() -> void:
	guia_actual = ((int(guia_actual) + 1) % 4) as GuiaComposicion
	if _guide_ctrl: _guide_ctrl.queue_redraw()
	var nombres: Array[String] = ["TERCIOS", "CRUZ", "CINE 2.35:1", "LIMPIO"]
	_mostrar_toast("GUIA: " + nombres[int(guia_actual)])
	_refrescar_etiquetas_hud()

func _toggle_camara_vista() -> void:
	vista_tercera_persona = not vista_tercera_persona
	if vista_tercera_persona and is_instance_valid(_chase_cam):
		_chase_cam.current = true
		_mostrar_toast("CAMARA: 3RA PERSONA")
	elif is_instance_valid(_drone_cam):
		_drone_cam.current = true
		_mostrar_toast("CAMARA: GIMBAL 1P")
	_refrescar_etiquetas_hud()

func _toggle_luz() -> void:
	luz_encendida = not luz_encendida
	if is_instance_valid(_spotlight):
		_spotlight.visible = luz_encendida
	_mostrar_toast("LUZ LED: " + ("ENCENDIDA" if luz_encendida else "APAGADA"))
	_refrescar_etiquetas_hud()

func _toggle_hud_oculto() -> void:
	hud_oculto = not hud_oculto
	if _hud_root: _hud_root.visible = not hud_oculto
	if _restore_hud_btn: _restore_hud_btn.visible = hud_oculto
	if hud_oculto:
		_joy_left_vec = Vector2.ZERO
		_joy_right_vec = Vector2.ZERO
		_actualizar_joy_knob(_joy_left_pad, _joy_left_knob, Vector2.ZERO)
		_actualizar_joy_knob(_joy_right_pad, _joy_right_knob, Vector2.ZERO)
		_mouse_dragging = false
		if is_instance_valid(_settings_drawer):
			_settings_drawer.visible = false
		var conduciendo: bool = is_instance_valid(player) and ((player.get("_conduciendo") == true) or (player.get("conduciendo") == true))
		_set_personaje_visible_para_dron(not conduciendo)
		_set_control_jugador_activo(true)
		_restaurar_huds_juego()
		_activar_camara_dron()
		_mostrar_toast("UI JUEGO ACTIVA • CAMARA DRON FIJA")
	else:
		_ocultar_huds_juego()
		_set_control_jugador_activo(false)
		_set_personaje_visible_para_dron(true)
		_activar_camara_dron()
		_mostrar_toast("UI DRON ACTIVA")

func _agregar_waypoint() -> void:
	if _waypoints.size() >= 6:
		_mostrar_toast("MAXIMO 6 PUNTOS EN RUTA")
		return
	_waypoints.append({
		"pos": global_position,
		"yaw": _yaw,
		"pitch": _gimbal_pitch,
		"fov": _target_fov,
	})
	if _lbl_waypoints: _lbl_waypoints.text = "RUTA %d/6" % _waypoints.size()
	_mostrar_toast("PUNTO %d GUARDADO" % _waypoints.size())

func _iniciar_ruta_cine() -> void:
	if _waypoints.size() < 2:
		_mostrar_toast("AGREGA AL MENOS 2 PUNTOS")
		return
	_ruta_seg = 0
	_ruta_t = 0.0
	_ruta_activa = true
	modo_actual = ModoVuelo.RUTA
	_refrescar_etiquetas_hud()
	_mostrar_toast("REPRODUCIENDO RUTA CINE...")

func _limpiar_waypoints() -> void:
	_waypoints.clear()
	_ruta_activa = false
	if _lbl_waypoints: _lbl_waypoints.text = "RUTA 0/6"
	_mostrar_toast("RUTA LIMPIADA")

func _exit_tree() -> void:
	if Engine.has_meta("dron_camara_activa"):
		Engine.remove_meta("dron_camara_activa")

func aterrizar() -> void:
	if is_instance_valid(_audio_dron):
		_audio_dron.stop()
	if Engine.has_meta("dron_camara_activa"):
		Engine.remove_meta("dron_camara_activa")
	if is_instance_valid(_grabador) and _grabador.esta_grabando:
		_grabador.detener_grabacion()
		_media_creada = true
	_set_personaje_visible_para_dron(false)
	_set_control_jugador_activo(true)
	_restaurar_huds_juego()
	_activar_camara_juego()
	Input.mouse_mode = _prev_mouse_mode
	emit_signal("dron_aterrizado", _media_creada)
	queue_free()

# ══════════════════════════════════════════════════════════════════════════════
# TELEMETRÍA Y HELPERS UI
# ══════════════════════════════════════════════════════════════════════════════

func _actualizar_telemetria_hud() -> void:
	var alt := maxf(0.0, global_position.y - (_home_pos.y - 4.2))
	var kmh := _velocity.length() * 3.6
	var dist := global_position.distance_to(_home_pos)
	if _lbl_modo: _lbl_modo.text = "MODO: " + _nombre_modo(modo_actual)
	if _lbl_alt: _lbl_alt.text = "ALT %.1fm" % alt
	if _lbl_vel: _lbl_vel.text = "VEL %d km/h" % int(kmh)
	if _lbl_dist: _lbl_dist.text = "DIST %dm" % int(dist)
	if _lbl_bat:
		_lbl_bat.text = "BAT %d%%" % int(_battery_pct)
		_lbl_bat.add_theme_color_override("font_color", C_GREEN if _battery_pct > 25.0 else C_CRIMSON)
	if _lbl_target:
		_lbl_target.text = "🎯 FIJADO" if _has_target_lock else "SIN FIJAR"
		_lbl_target.add_theme_color_override("font_color", C_AMBER if _has_target_lock else C_TEXT_DIM)

	if is_instance_valid(_grabador) and _grabador.esta_grabando:
		var secs := float(Time.get_ticks_msec() - _grabador._start_msec) / 1000.0
		var mm := int(secs) / 60
		var ss := int(secs) % 60
		if _lbl_rec:
			_lbl_rec.text = "REC %02d:%02d (%dF)" % [mm, ss, _grabador._frame_count]
			_lbl_rec.add_theme_color_override("font_color", C_CRIMSON)
		if _rec_dot:
			_rec_dot.modulate.a = 1.0 if int(secs * 2.0) % 2 == 0 else 0.25

func _nombre_modo(m: ModoVuelo) -> String:
	return ["LIBRE", "ORBITA", "SEGUIR", "DRONIE", "CENITAL", "RUTA", "RTH"][int(m)]

func _mostrar_toast(msg: String) -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_lbl):
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		if is_instance_valid(_toast_panel): _toast_panel.visible = false
	)

func _toggle_settings_drawer() -> void:
	if not is_instance_valid(_settings_drawer):
		return
	_settings_drawer.visible = not _settings_drawer.visible
	_refrescar_etiquetas_hud()

func _set_btn_cuadrado_texto(btn: Button, txt: String) -> void:
	if not is_instance_valid(btn):
		return
	var lbl := btn.find_child("Lbl", true, false) as Label
	if lbl:
		lbl.text = txt
	else:
		btn.text = txt

func _refrescar_etiquetas_hud() -> void:
	_set_btn_cuadrado_texto(_btn_fijar, "FIJADO" if _has_target_lock else "FIJAR")
	_set_btn_cuadrado_texto(_btn_modo, _nombre_modo(modo_actual))
	_set_btn_cuadrado_texto(_btn_ajustes, "CERRAR" if (is_instance_valid(_settings_drawer) and _settings_drawer.visible) else "MAS")
	_set_btn_cuadrado_texto(_btn_lente, str(LENTES[lente_idx]["nombre"]))
	_set_btn_cuadrado_texto(_btn_filtro, FILTROS[filtro_idx])
	var v_names: Array[String] = ["CINE", "NORMAL", "SPORT"]
	_set_btn_cuadrado_texto(_btn_vel, v_names[int(perfil_vel)])
	var g_names: Array[String] = ["TERCIOS", "CRUZ", "2.35:1", "LIMPIO"]
	_set_btn_cuadrado_texto(_btn_guia, g_names[int(guia_actual)])
	_set_btn_cuadrado_texto(_btn_vista, "VISTA 3P" if vista_tercera_persona else "VISTA 1P")
	_set_btn_cuadrado_texto(_btn_luz, "LUZ ON" if luz_encendida else "LUZ OFF")

func _crear_boton_cuadrado_hud(texto: String, accent: Color, cb: Callable, min_sz: Vector2, icon_path: String, icon_sz: int, font_sz: int) -> Button:
	var b := Button.new()
	b.text = ""
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = min_sz

	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.34, accent.g * 0.34, accent.b * 0.34, 0.90) if accent != C_SURFACE else Color(0.07, 0.08, 0.10, 0.84)
	st.set_border_width_all(1)
	st.border_color = Color(accent.r, accent.g, accent.b, 0.72) if accent != C_SURFACE else C_BORDER
	st.set_corner_radius_all(20)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 8
	b.add_theme_stylebox_override("normal", st)

	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = st.bg_color.lightened(0.14)
	st_h.border_color = C_AMBER
	b.add_theme_stylebox_override("hover", st_h)
	b.add_theme_stylebox_override("pressed", st_h)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)

	if not icon_path.is_empty():
		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(icon_sz, icon_sz)
		ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.texture = load(icon_path) as Texture2D
		vb.add_child(ico)

	var lbl := Label.new()
	lbl.name = "Lbl"
	lbl.text = texto
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font: lbl.add_theme_font_override("font", _font)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", C_TEXT)
	vb.add_child(lbl)

	b.pressed.connect(cb)
	return b

func _estilo_vidrio(radius: int = 10, border_col: Color = C_BORDER, pad: int = 10) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = C_BG_GLASS
	st.set_border_width_all(1)
	st.border_color = border_col
	st.set_corner_radius_all(radius)
	st.set_content_margin_all(pad)
	st.shadow_color = Color(0, 0, 0, 0.40)
	st.shadow_size = 6
	return st

func _crear_badge_telemetria(texto: String, col: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font: l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _crear_boton_hud(texto: String, accent: Color, cb: Callable, font_sz: int = 18, min_sz: Vector2 = Vector2(0, 64), icon_path: String = "", icon_w: int = 28) -> Button:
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
			b.add_theme_constant_override("h_separation", 10)
			b.add_theme_color_override("icon_normal_color", C_TEXT)
			b.add_theme_color_override("icon_hover_color", C_AMBER)
			b.add_theme_color_override("icon_pressed_color", C_AMBER)
	if _font: b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", C_TEXT)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.35, accent.g * 0.35, accent.b * 0.35, 0.88) if accent != C_SURFACE else Color(0.11, 0.13, 0.16, 0.86)
	st.set_border_width_all(1)
	st.border_color = accent if accent != C_SURFACE else C_BORDER
	st.set_corner_radius_all(12)
	st.set_content_margin_all(6)
	b.add_theme_stylebox_override("normal", st)

	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = st.bg_color.lightened(0.15)
	st_h.border_color = C_AMBER
	b.add_theme_stylebox_override("hover", st_h)
	b.add_theme_stylebox_override("pressed", st_h)

	b.pressed.connect(cb)
	return b
