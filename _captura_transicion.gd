extends SceneTree

const RP = preload("res://addons/road-generator/nodes/road_point.gd")
var ctrl = null
var frames := 0

func _initialize() -> void:
	ctrl = load("res://mundo/editor_mapas/ControladorCarreteras.gd").new()
	root.add_child(ctrl)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.11, 0.13, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.9
	env.environment = e
	root.add_child(env)

	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, -30, 0)
	sol.light_energy = 1.5
	root.add_child(sol)

func _process(_d: float) -> bool:
	frames += 1
	if frames == 2:
		_construir()
		return false
	if frames < 10:
		return false
	var img := root.get_texture().get_image()
	img.save_png("C:/Users/johan/AppData/Local/Temp/transicion_carriles.png")
	print("GUARDADO transicion_carriles.png")
	quit()
	return true

func _construir() -> void:
	# Cadena 1: 2 -> 4 -> 2 sin sesgo (transición simétrica)
	_cadena(Vector3(0, 0, 0), 0.0)
	# Cadena 2: 2 -> 4 -> 2 con sesgo +3.6 (carril extra a la izquierda)
	_cadena(Vector3(40, 0, 0), 3.6)
	# Cadena 3: 2 -> 4 -> 2 con sesgo -3.6 (carril extra a la derecha)
	_cadena(Vector3(80, 0, 0), -3.6)
	# Cadena 4: tramo ancho de dos vanos, sesgo solo en el punto de transición
	_cadena_larga(Vector3(120, 0, 0))
	ctrl.road_container.update_edges()
	ctrl.road_container.rebuild_segments(true)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 105.0
	cam.position = Vector3(62, 95, 105)
	root.add_child(cam)
	cam.look_at(Vector3(62, 0, 32))
	cam.make_current()

func _punto(vals: Array, pos: Vector3) -> Node:
	var rp = RP.new()
	rp.container = ctrl.road_container
	ctrl.road_container.add_child(rp)
	rp.global_position = pos
	var dirs: Array[RoadPoint.LaneDir] = []
	for v in vals:
		dirs.append(RoadPoint.LaneDir.REVERSE if int(v) == 0 else RoadPoint.LaneDir.FORWARD)
	rp.traffic_dir = dirs
	rp.lane_width = 3.6
	rp.shoulder_width_l = 1.2
	rp.shoulder_width_r = 1.2
	return rp

func _cadena(orig: Vector3, bias: float) -> void:
	var a = _punto([0, 1], orig + Vector3(0, 0, 0))
	var b = _punto([0, 0, 1, 1], orig + Vector3(0, 0, 30))
	var c = _punto([0, 1], orig + Vector3(0, 0, 60))
	b.lane_bias = bias
	a.connect_roadpoint(0, b, 1)
	b.connect_roadpoint(0, c, 1)

func _cadena_larga(orig: Vector3) -> void:
	var a = _punto([0, 1], orig + Vector3(0, 0, 0))
	var b = _punto([0, 0, 1, 1], orig + Vector3(0, 0, 26))
	var b2 = _punto([0, 0, 1, 1], orig + Vector3(0, 0, 46))
	var c = _punto([0, 1], orig + Vector3(0, 0, 72))
	b.lane_bias = 3.6
	a.connect_roadpoint(0, b, 1)
	b.connect_roadpoint(0, b2, 1)
	b2.connect_roadpoint(0, c, 1)
