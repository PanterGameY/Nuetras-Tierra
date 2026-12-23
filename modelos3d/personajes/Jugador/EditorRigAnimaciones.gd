extends Node3D

# ==============================================================================
# EDITOR_RIG_ANIMACIONES.GD — Controlador de Rig 3D Dinámico (Gizmos 3D + UI Mínima)
# Sistema "Nuestra Tierra 2.0" - Glassmorphism Automotriz
# ==============================================================================

const RUTA_MODELO := "res://modelos3d/personajes/Jugador/personaje_humano_modular.glb"
const RUTA_CARPETA_ANIMS := "res://modelos3d/personajes/Jugador/animaciones"
const RUTA_FONT_MODERNIZ := "res://recursos/fonts/Moderniz.otf"
const RUTA_MAIN_MENU := "res://interfaz/pantallas/menu_principal/MainMenuModerno.tscn"

const C_BG_GLASS := Color(0.06, 0.07, 0.08, 0.86)
const C_CARD := Color(0.09, 0.10, 0.12, 0.90)
const C_BORDER_FROST := Color(0.78, 0.81, 0.85, 0.22)
const C_AMBER := Color(0.88, 0.68, 0.28, 0.95)
const C_CRIMSON := Color(0.78, 0.28, 0.26, 0.95)
const C_TEXT := Color(0.92, 0.94, 0.96, 0.98)

const HUESOS_PRINCIPALES := [
	"Root", "Hips", "Spine", "Chest", "Neck", "Head",
	"Shoulder_L", "UpperArm_L", "Forearm_L", "Hand_L",
	"Shoulder_R", "UpperArm_R", "Forearm_R", "Hand_R",
	"Thigh_L", "Shin_L", "Foot_L", "Toe_L",
	"Thigh_R", "Shin_R", "Foot_R", "Toe_R"
]

const HUESOS_DEDOS := [
	"Thumb_1_L", "Thumb_2_L", "Index_1_L", "Index_2_L", "Middle_1_L", "Middle_2_L", "Ring_1_L", "Ring_2_L", "Pinky_1_L", "Pinky_2_L",
	"Thumb_1_R", "Thumb_2_R", "Index_1_R", "Index_2_R", "Middle_1_R", "Middle_2_R", "Ring_1_R", "Ring_2_R", "Pinky_1_R", "Pinky_2_R"
]

var _font: Font = null
var _modelo: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null

# Controladores 3D (esferas de articulación + gizmo de rotación X/Y/Z)
var _controles_3d: Dictionary = {} # bone_name -> { "mesh": MeshInstance3D, "mat": StandardMaterial3D, "es_dedo": bool }
var _gizmo_root: Node3D = null
var _aros_gizmo: Dictionary = {} # "X"/"Y"/"Z" -> { "mesh": MeshInstance3D, "mat": StandardMaterial3D, "color": Color }
var _mostrar_dedos: bool = false

# Cámara orbital
var _cam_pivot: Node3D = null
var _cam: Camera3D = null
var _yaw: float = 22.0
var _pitch: float = -12.0
var _dist: float = 2.55
var _target_pos: Vector3 = Vector3(0.0, 0.92, 0.0)

# Interacción 3D
enum ModoDrag { NINGUNO, ORBITAR, PAN, GIZMO_ROT }
var _modo_drag: ModoDrag = ModoDrag.NINGUNO
var _eje_activo: String = "" # "X", "Y", "Z"
var _eje_hover: String = ""
var _hueso_actual: String = "Hips"
var _hueso_hover: String = ""
var _rot_inicial_hueso: Quaternion = Quaternion.IDENTITY
var _angulo_arrastre_acum: float = 0.0
var _tangent_2d: Vector2 = Vector2.RIGHT

# Animación
var _anim_actual: String = "Idle"
var _reproduciendo: bool = false
var _velocidad: float = 1.0
var _actualizando_ui: bool = false

# UI mínima flotante
var _ui_layer: CanvasLayer = null
var _lbl_hueso: Label = null
var _lbl_angulos: Label = null
var _lbl_estado: Label = null
var _opt_anim: OptionButton = null
var _slider_tiempo: HSlider = null
var _lbl_tiempo: Label = null
var _btn_play: Button = null
var _btn_dedos: Button = null


func _ready() -> void:
	if ResourceLoader.exists(RUTA_FONT_MODERNIZ):
		_font = load(RUTA_FONT_MODERNIZ)
	_crear_estudio_3d()
	_cargar_personaje()
	_crear_controles_3d()
	_crear_gizmo_rotacion()
	_crear_ui_minima()
	_cargar_lista_animaciones()
	_seleccionar_hueso("Hips")


func _crear_estudio_3d() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.055, 0.065, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.42, 0.48, 1.0)
	env.ambient_light_energy = 0.90
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var luz_key := DirectionalLight3D.new()
	luz_key.light_energy = 1.55
	luz_key.shadow_enabled = true
	luz_key.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	add_child(luz_key)

	var luz_rim := DirectionalLight3D.new()
	luz_rim.light_color = Color(0.95, 0.78, 0.45, 1.0)
	luz_rim.light_energy = 0.75
	luz_rim.rotation_degrees = Vector3(-25.0, -145.0, 0.0)
	add_child(luz_rim)

	var piso := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.35; cyl.bottom_radius = 1.40; cyl.height = 0.03
	piso.mesh = cyl
	piso.position = Vector3(0.0, -0.015, 0.0)
	var mat_p := StandardMaterial3D.new()
	mat_p.albedo_color = Color(0.08, 0.09, 0.11, 1.0)
	mat_p.roughness = 0.8
	piso.material_override = mat_p
	add_child(piso)

	_cam_pivot = Node3D.new()
	_cam_pivot.position = _target_pos
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam_pivot.add_child(_cam)
	_actualizar_camara()


func _cargar_personaje() -> void:
	if not ResourceLoader.exists(RUTA_MODELO):
		return
	var escena := load(RUTA_MODELO) as PackedScene
	if not escena:
		return
	_modelo = escena.instantiate() as Node3D
	_modelo.rotation.y = PI
	add_child(_modelo)

	_skeleton = _modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	_anim_player = _modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim_player:
		_anim_player.playback_default_blend_time = 0.25


func _crear_controles_3d() -> void:
	if not _skeleton:
		return
	for bname in HUESOS_PRINCIPALES + HUESOS_DEDOS:
		if _skeleton.find_bone(bname) < 0:
			continue
		var es_dedo: bool = HUESOS_DEDOS.has(bname)
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.011 if es_dedo else 0.028
		s.height = s.radius * 2.0
		m.mesh = s
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = _color_base_hueso(bname)
		m.material_override = mat
		m.visible = not es_dedo
		add_child(m)
		_controles_3d[bname] = {"mesh": m, "mat": mat, "es_dedo": es_dedo}


func _color_base_hueso(bname: String) -> Color:
	if bname.ends_with("_L"):
		return Color(0.32, 0.80, 0.98, 0.80)
	if bname.ends_with("_R"):
		return Color(0.96, 0.44, 0.42, 0.80)
	return Color(0.85, 0.88, 0.92, 0.80)


func _crear_gizmo_rotacion() -> void:
	_gizmo_root = Node3D.new()
	add_child(_gizmo_root)

	var defs := [
		["X", Color(0.95, 0.28, 0.28, 0.92), Vector3(0.0, 0.0, 90.0)],
		["Y", Color(0.30, 0.92, 0.45, 0.92), Vector3(0.0, 0.0, 0.0)],
		["Z", Color(0.28, 0.62, 0.98, 0.92), Vector3(90.0, 0.0, 0.0)],
	]
	for d in defs:
		var eje: String = d[0]
		var col: Color = d[1]
		var rot_deg: Vector3 = d[2]
		var mi := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.148
		torus.outer_radius = 0.162
		torus.rings = 40
		torus.ring_segments = 12
		mi.mesh = torus
		mi.rotation_degrees = rot_deg
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = col
		mi.material_override = mat
		_gizmo_root.add_child(mi)
		_aros_gizmo[eje] = {"mesh": mi, "mat": mat, "color": col}


func _process(delta: float) -> void:
	if _reproduciendo and _anim_player and _anim_player.has_animation(_anim_actual):
		var anim := _anim_player.get_animation(_anim_actual)
		if anim:
			var t := _anim_player.current_animation_position + delta * _velocidad
			if t >= anim.length:
				t = fmod(t, maxf(0.01, anim.length))
			_anim_player.seek(t, true)
			_sincronizar_timeline_ui(t, anim.length)

	_actualizar_controles_3d()


func _actualizar_controles_3d() -> void:
	if not _skeleton:
		return
	for bname in _controles_3d.keys():
		var info: Dictionary = _controles_3d[bname]
		var mi: MeshInstance3D = info["mesh"]
		var mat: StandardMaterial3D = info["mat"]
		var es_dedo: bool = info["es_dedo"]
		mi.visible = (not es_dedo) or _mostrar_dedos
		if not mi.visible:
			continue
		var idx := _skeleton.find_bone(bname)
		if idx >= 0:
			mi.global_position = _skeleton.global_transform * _skeleton.get_bone_global_pose(idx).origin
		var sel: bool = (str(bname) == _hueso_actual)
		var hov: bool = (str(bname) == _hueso_hover)
		if sel:
			mat.albedo_color = C_AMBER
			mi.scale = Vector3.ONE * 1.45
		elif hov:
			mat.albedo_color = Color.WHITE
			mi.scale = Vector3.ONE * 1.3
		else:
			mat.albedo_color = _color_base_hueso(bname)
			mi.scale = Vector3.ONE

	# Posicionar el gizmo 3D sobre el hueso seleccionado (alineado a su orientación global)
	var b_idx := _skeleton.find_bone(_hueso_actual)
	if b_idx >= 0 and _gizmo_root:
		var g_pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(b_idx)
		_gizmo_root.global_position = g_pose.origin
		_gizmo_root.global_basis = g_pose.basis.orthonormalized()
		var esc := 0.48 if HUESOS_DEDOS.has(_hueso_actual) else 1.0
		_gizmo_root.scale = Vector3.ONE * esc

	for eje in _aros_gizmo.keys():
		var a_info: Dictionary = _aros_gizmo[eje]
		var mat_a: StandardMaterial3D = a_info["mat"]
		var base_c: Color = a_info["color"]
		if eje == _eje_activo:
			mat_a.albedo_color = C_AMBER
		elif eje == _eje_hover:
			mat_a.albedo_color = Color.WHITE
		else:
			mat_a.albedo_color = base_c

	_actualizar_texto_angulos()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_dist = clampf(_dist - 0.16, 0.45, 5.0)
			_actualizar_camara()
			return
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_dist = clampf(_dist + 0.16, 0.45, 5.0)
			_actualizar_camara()
			return

		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_modo_drag = ModoDrag.PAN if mb.pressed else ModoDrag.NINGUNO
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				# 1) Primero probar si tocó un aro del Gizmo 3D
				var hit_gizmo := _raycast_gizmo_hit(mb.position)
				var eje: String = hit_gizmo["eje"]
				if eje != "":
					_modo_drag = ModoDrag.GIZMO_ROT
					_eje_activo = eje
					_reproduciendo = false
					if _btn_play: _btn_play.text = "PLAY"
					var idx := _skeleton.find_bone(_hueso_actual)
					if idx >= 0:
						_rot_inicial_hueso = _skeleton.get_bone_pose_rotation(idx)
					_angulo_arrastre_acum = 0.0
					# Calcular tangente 2D exacta en pantalla para rotación positiva
					var centro := _gizmo_root.global_position
					var b := _gizmo_root.global_basis.orthonormalized()
					var ax_w := b.x if eje == "X" else (b.y if eje == "Y" else b.z)
					var r_vec: Vector3 = hit_gizmo["hit"] - centro
					var tang_3d := ax_w.cross(r_vec).normalized()
					var p0 := _cam.unproject_position(centro + r_vec)
					var p1 := _cam.unproject_position(centro + r_vec + tang_3d * 0.05)
					_tangent_2d = (p1 - p0).normalized()
					if _tangent_2d.length_squared() < 0.01:
						_tangent_2d = Vector2.RIGHT
					return

				# 2) Probar si tocó una esfera 3D de hueso
				var hueso := _raycast_hueso(mb.position)
				if hueso != "":
					_seleccionar_hueso(hueso)
					return

				# 3) Espacio vacío -> Orbitar cámara
				_modo_drag = ModoDrag.ORBITAR
			else:
				_modo_drag = ModoDrag.NINGUNO
				_eje_activo = ""

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _modo_drag == ModoDrag.GIZMO_ROT and _skeleton:
			_angulo_arrastre_acum += mm.relative.dot(_tangent_2d) * 0.65
			var idx := _skeleton.find_bone(_hueso_actual)
			if idx >= 0:
				var axis := Vector3.RIGHT if _eje_activo == "X" else (Vector3.UP if _eje_activo == "Y" else Vector3.BACK)
				var delta_q := Quaternion(axis, deg_to_rad(_angulo_arrastre_acum))
				_skeleton.set_bone_pose_rotation(idx, _rot_inicial_hueso * delta_q)
		elif _modo_drag == ModoDrag.ORBITAR:
			_yaw -= mm.relative.x * 0.45
			_pitch = clampf(_pitch - mm.relative.y * 0.35, -75.0, 45.0)
			_actualizar_camara()
		elif _modo_drag == ModoDrag.PAN:
			_target_pos.y = clampf(_target_pos.y + mm.relative.y * 0.004, 0.1, 1.8)
			_actualizar_camara()
		else:
			_eje_hover = _raycast_gizmo(mm.position)
			_hueso_hover = "" if _eje_hover != "" else _raycast_hueso(mm.position)


func _raycast_hueso(screen_pos: Vector2) -> String:
	if not _cam or not _skeleton:
		return ""
	var ro := _cam.project_ray_origin(screen_pos)
	var rd := _cam.project_ray_normal(screen_pos)
	var mejor := ""
	var mejor_dist := 999.0
	for bname in _controles_3d.keys():
		var info: Dictionary = _controles_3d[bname]
		var mi: MeshInstance3D = info["mesh"]
		if not mi.visible:
			continue
		var p := mi.global_position
		var radio := 0.022 if info["es_dedo"] else 0.048
		var v := p - ro
		var t := v.dot(rd)
		if t < 0.0:
			continue
		var d_perp := (ro + rd * t - p).length()
		if d_perp <= radio and t < mejor_dist:
			mejor_dist = t
			mejor = bname
	return mejor


func _raycast_gizmo(screen_pos: Vector2) -> String:
	return _raycast_gizmo_hit(screen_pos)["eje"]


func _raycast_gizmo_hit(screen_pos: Vector2) -> Dictionary:
	if not _cam or not _gizmo_root:
		return {"eje": "", "hit": Vector3.ZERO}
	var ro := _cam.project_ray_origin(screen_pos)
	var rd := _cam.project_ray_normal(screen_pos)
	var esc := _gizmo_root.scale.x
	var radio := 0.155 * esc
	var tol := 0.032 * esc
	var centro := _gizmo_root.global_position
	var b := _gizmo_root.global_basis.orthonormalized()

	var mejor_eje := ""
	var mejor_hit := Vector3.ZERO
	var mejor_t := 999.0
	for eje_item in [["X", b.x], ["Y", b.y], ["Z", b.z]]:
		var eje: String = eje_item[0]
		var n: Vector3 = eje_item[1]
		var denom := rd.dot(n)
		if absf(denom) < 0.08:
			continue
		var t := (centro - ro).dot(n) / denom
		if t < 0.0:
			continue
		var hit := ro + rd * t
		var dist_ring := absf((hit - centro).length() - radio)
		if dist_ring <= tol and t < mejor_t:
			mejor_t = t
			mejor_eje = eje
			mejor_hit = hit
	return {"eje": mejor_eje, "hit": mejor_hit}


func _actualizar_camara() -> void:
	if not _cam_pivot or not _cam:
		return
	_cam_pivot.position = _target_pos
	_cam_pivot.rotation_degrees = Vector3(_pitch, _yaw, 0.0)
	_cam.position = Vector3(0.0, 0.0, _dist)


# --- INTERFAZ MÍNIMA FLOTANTE ---
func _crear_ui_minima() -> void:
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font:
		var tema := Theme.new()
		tema.default_font = _font
		tema.default_font_size = 17
		root.theme = tema
	_ui_layer.add_child(root)

	# 1. Píldora flotante superior izquierda (Hueso activo + acciones rápidas)
	var pill_izq := PanelContainer.new()
	pill_izq.offset_left = 28.0
	pill_izq.offset_top = 24.0
	pill_izq.offset_right = 560.0
	pill_izq.add_theme_stylebox_override("panel", _sb_glass())
	root.add_child(pill_izq)

	var vb_izq := VBoxContainer.new()
	vb_izq.add_theme_constant_override("separation", 8)
	pill_izq.add_child(vb_izq)

	var hb_tit := HBoxContainer.new()
	hb_tit.add_theme_constant_override("separation", 12)
	vb_izq.add_child(hb_tit)

	_lbl_hueso = Label.new()
	_lbl_hueso.text = "Hips"
	_lbl_hueso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_hueso.add_theme_font_size_override("font_size", 28)
	_lbl_hueso.add_theme_color_override("font_color", C_AMBER)
	hb_tit.add_child(_lbl_hueso)

	_lbl_angulos = Label.new()
	_lbl_angulos.text = "0°  0°  0°"
	_lbl_angulos.add_theme_font_size_override("font_size", 18)
	_lbl_angulos.add_theme_color_override("font_color", C_TEXT)
	hb_tit.add_child(_lbl_angulos)

	var hb_acc := HBoxContainer.new()
	hb_acc.add_theme_constant_override("separation", 8)
	vb_izq.add_child(hb_acc)

	var b_kf := _crear_boton("KEYFRAME", Vector2(126, 44), false, true)
	b_kf.pressed.connect(_guardar_keyframe_actual)
	hb_acc.add_child(b_kf)

	var b_esp := _crear_boton("ESPEJAR", Vector2(106, 44))
	b_esp.pressed.connect(_espejar_hueso_actual)
	hb_acc.add_child(b_esp)

	var b_rst := _crear_boton("RESET", Vector2(92, 44))
	b_rst.pressed.connect(_resetear_hueso_actual)
	hb_acc.add_child(b_rst)

	_btn_dedos = _crear_boton("DEDOS", Vector2(94, 44))
	_btn_dedos.pressed.connect(func():
		_mostrar_dedos = not _mostrar_dedos
		_btn_dedos.add_theme_color_override("font_color", C_AMBER if _mostrar_dedos else C_TEXT)
	)
	hb_acc.add_child(_btn_dedos)

	_lbl_estado = Label.new()
	_lbl_estado.text = "Toca una esfera 3D para elegir hueso - Arrastra un aro X/Y/Z para rotar"
	_lbl_estado.add_theme_font_size_override("font_size", 13)
	_lbl_estado.add_theme_color_override("font_color", Color(0.65, 0.70, 0.76, 0.9))
	vb_izq.add_child(_lbl_estado)

	# 2. Píldora flotante superior derecha (Vistas + Salir)
	var hb_der := HBoxContainer.new()
	hb_der.anchor_left = 1.0
	hb_der.anchor_right = 1.0
	hb_der.offset_left = -560.0
	hb_der.offset_top = 24.0
	hb_der.offset_right = -28.0
	hb_der.alignment = BoxContainer.ALIGNMENT_END
	hb_der.add_theme_constant_override("separation", 10)
	root.add_child(hb_der)

	for cam_p in [["FRENTE", 0.0, -8.0, 2.5, 0.92], ["PERFIL", 90.0, -8.0, 2.5, 0.92], ["3/4", 24.0, -12.0, 2.55, 0.92]]:
		var b := _crear_boton(cam_p[0], Vector2(106, 52))
		b.pressed.connect(func():
			_yaw = cam_p[1]; _pitch = cam_p[2]; _dist = cam_p[3]; _target_pos.y = cam_p[4]
			_actualizar_camara()
		)
		hb_der.add_child(b)

	var b_salir := _crear_boton("SALIR", Vector2(124, 52), true)
	b_salir.pressed.connect(func():
		if ResourceLoader.exists(RUTA_MAIN_MENU):
			get_tree().change_scene_to_file(RUTA_MAIN_MENU)
	)
	hb_der.add_child(b_salir)

	# 3. Barra inferior compacta (Timeline)
	var dock := PanelContainer.new()
	dock.anchor_top = 1.0
	dock.anchor_right = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = 28.0
	dock.offset_top = -132.0
	dock.offset_right = -28.0
	dock.offset_bottom = -20.0
	dock.add_theme_stylebox_override("panel", _sb_glass())
	root.add_child(dock)

	var vb_dock := VBoxContainer.new()
	vb_dock.add_theme_constant_override("separation", 8)
	dock.add_child(vb_dock)

	var hb_top := HBoxContainer.new()
	hb_top.add_theme_constant_override("separation", 10)
	vb_dock.add_child(hb_top)

	_opt_anim = OptionButton.new()
	_opt_anim.custom_minimum_size = Vector2(280, 48)
	_opt_anim.focus_mode = Control.FOCUS_NONE
	_opt_anim.item_selected.connect(_on_anim_seleccionada)
	hb_top.add_child(_opt_anim)

	var b_new := _crear_boton("+ NUEVA", Vector2(118, 48))
	b_new.pressed.connect(_crear_nueva_animacion)
	hb_top.add_child(b_new)

	_btn_play = _crear_boton("PLAY", Vector2(110, 48), false, true)
	_btn_play.pressed.connect(_toggle_reproduccion)
	hb_top.add_child(_btn_play)

	for spd in [0.5, 1.0]:
		var bs := _crear_boton(str(spd) + "x", Vector2(74, 48))
		bs.pressed.connect(func(): _velocidad = spd)
		hb_top.add_child(bs)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_top.add_child(sp)

	_lbl_tiempo = Label.new()
	_lbl_tiempo.text = "0.00s / 1.00s"
	_lbl_tiempo.add_theme_font_size_override("font_size", 18)
	_lbl_tiempo.add_theme_color_override("font_color", C_AMBER)
	hb_top.add_child(_lbl_tiempo)

	var b_save := _crear_boton("GUARDAR .TRES", Vector2(180, 48), false, true)
	b_save.pressed.connect(_guardar_animacion_tres)
	hb_top.add_child(b_save)

	_slider_tiempo = HSlider.new()
	_slider_tiempo.min_value = 0.0; _slider_tiempo.max_value = 1.0; _slider_tiempo.step = 0.01
	_slider_tiempo.custom_minimum_size = Vector2(0, 28)
	_slider_tiempo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider_tiempo.value_changed.connect(_on_timeline_scrub)
	vb_dock.add_child(_slider_tiempo)


func _sb_glass(bg: Color = C_BG_GLASS, border: Color = C_BORDER_FROST, radio: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(1)
	sb.border_color = border
	sb.set_corner_radius_all(radio)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 10
	sb.content_margin_left = 16; sb.content_margin_right = 16
	sb.content_margin_top = 12; sb.content_margin_bottom = 12
	return sb


func _crear_boton(texto: String, min_sz: Vector2, peligro: bool = false, ambar: bool = false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := Color(0.16, 0.09, 0.09, 0.72) if peligro else (C_AMBER if ambar else C_CARD)
	var bd := C_CRIMSON if peligro else (Color(0.96, 0.82, 0.52, 0.95) if ambar else C_BORDER_FROST)
	b.add_theme_stylebox_override("normal", _sb_glass(bg, bd, 10))
	b.add_theme_stylebox_override("hover", _sb_glass(bg.lightened(0.12), C_AMBER if not peligro else C_CRIMSON, 10))
	b.add_theme_stylebox_override("pressed", _sb_glass(bg.darkened(0.1), C_AMBER, 10))
	b.add_theme_color_override("font_color", Color(0.06, 0.07, 0.08, 1.0) if ambar else C_TEXT)
	return b


# --- ACCIONES ---
func _seleccionar_hueso(nombre: String) -> void:
	_hueso_actual = nombre
	if _lbl_hueso:
		_lbl_hueso.text = nombre
	_actualizar_texto_angulos()


func _actualizar_texto_angulos() -> void:
	if not _skeleton or not _lbl_angulos:
		return
	var idx := _skeleton.find_bone(_hueso_actual)
	if idx >= 0:
		var e := _skeleton.get_bone_pose_rotation(idx).get_euler() * (180.0 / PI)
		_lbl_angulos.text = "X:%d°  Y:%d°  Z:%d°" % [roundi(e.x), roundi(e.y), roundi(e.z)]


func _resetear_hueso_actual() -> void:
	if not _skeleton:
		return
	var idx := _skeleton.find_bone(_hueso_actual)
	if idx >= 0:
		_skeleton.set_bone_pose_rotation(idx, _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion())
		_skeleton.set_bone_pose_position(idx, _skeleton.get_bone_rest(idx).origin)


func _espejar_hueso_actual() -> void:
	if not _skeleton:
		return
	var otro := ""
	if _hueso_actual.ends_with("_L"):
		otro = _hueso_actual.substr(0, _hueso_actual.length() - 2) + "_R"
	elif _hueso_actual.ends_with("_R"):
		otro = _hueso_actual.substr(0, _hueso_actual.length() - 2) + "_L"
	if otro == "":
		return
	var i1 := _skeleton.find_bone(_hueso_actual)
	var i2 := _skeleton.find_bone(otro)
	if i1 >= 0 and i2 >= 0:
		var q := _skeleton.get_bone_pose_rotation(i1)
		_skeleton.set_bone_pose_rotation(i2, Quaternion(q.x, -q.y, -q.z, q.w))
		_lbl_estado.text = "Pose espejada a " + otro


func _cargar_lista_animaciones() -> void:
	if not _anim_player or not _opt_anim:
		return
	_opt_anim.clear()
	var lista := _anim_player.get_animation_list()
	for i in range(lista.size()):
		_opt_anim.add_item(lista[i])
		if lista[i] == "Idle":
			_opt_anim.select(i)
	if lista.size() > 0:
		_on_anim_seleccionada(_opt_anim.selected)


func _on_anim_seleccionada(idx: int) -> void:
	if not _anim_player or idx < 0:
		return
	_anim_actual = _opt_anim.get_item_text(idx)
	_anim_player.assigned_animation = _anim_actual
	_anim_player.seek(0.0, true)
	var anim := _anim_player.get_animation(_anim_actual)
	if anim:
		_sincronizar_timeline_ui(0.0, anim.length)


func _toggle_reproduccion() -> void:
	_reproduciendo = not _reproduciendo
	_btn_play.text = "PAUSA" if _reproduciendo else "PLAY"


func _on_timeline_scrub(val: float) -> void:
	if _actualizando_ui or not _anim_player or not _anim_player.has_animation(_anim_actual):
		return
	_reproduciendo = false
	_btn_play.text = "PLAY"
	_anim_player.seek(val, true)
	var anim := _anim_player.get_animation(_anim_actual)
	if anim:
		_sincronizar_timeline_ui(val, anim.length)


func _sincronizar_timeline_ui(t: float, dur: float) -> void:
	_actualizando_ui = true
	_slider_tiempo.max_value = maxf(0.05, dur)
	_slider_tiempo.value = clampf(t, 0.0, dur)
	_lbl_tiempo.text = "%.2fs / %.2fs" % [t, dur]
	_actualizando_ui = false


func _crear_nueva_animacion() -> void:
	if not _anim_player:
		return
	var lib := _anim_player.get_animation_library("")
	if not lib:
		return
	var nombre := "NuevaAnim_%d" % (_anim_player.get_animation_list().size() + 1)
	var anim := Animation.new()
	anim.length = 1.0
	anim.loop_mode = Animation.LOOP_LINEAR
	lib.add_animation(nombre, anim)
	_cargar_lista_animaciones()
	for i in range(_opt_anim.item_count):
		if _opt_anim.get_item_text(i) == nombre:
			_opt_anim.select(i)
			_on_anim_seleccionada(i)
			break
	_lbl_estado.text = "Animación creada: " + nombre


func _guardar_keyframe_actual() -> void:
	if not _anim_player or not _skeleton or not _anim_player.has_animation(_anim_actual):
		return
	var anim := _anim_player.get_animation(_anim_actual)
	var idx := _skeleton.find_bone(_hueso_actual)
	if idx < 0:
		return
	var t := _slider_tiempo.value
	var path_str := "%s:%s" % [_anim_player.get_parent().get_path_to(_skeleton), _hueso_actual]
	var tr_rot := anim.find_track(path_str, Animation.TYPE_ROTATION_3D)
	if tr_rot < 0:
		tr_rot = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr_rot, path_str)
	anim.rotation_track_insert_key(tr_rot, t, _skeleton.get_bone_pose_rotation(idx))
	_lbl_estado.text = "Keyframe guardado: %s @ %.2fs" % [_hueso_actual, t]


func _guardar_animacion_tres() -> void:
	if not _anim_player or not _anim_player.has_animation(_anim_actual):
		return
	var anim := _anim_player.get_animation(_anim_actual)
	var ruta := "%s/%s.tres" % [RUTA_CARPETA_ANIMS, _anim_actual.to_lower().replace(" ", "_")]
	var err := ResourceSaver.save(anim, ruta)
	_lbl_estado.text = ("Guardado: " + ruta) if err == OK else ("Error al guardar (%d)" % err)
