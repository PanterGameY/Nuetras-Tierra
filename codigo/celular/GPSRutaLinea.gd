extends Node3D
class_name GPSRutaLinea

# ═══════════════════════════════════════════════════════════════════════
# GPSRutaLinea.gd — Solo calcula la ruta GPS via NavigationServer3D
# Los visuales (linea, marcador del jugador) se dibujan en 2D dentro
# del GPS del celular por CelularUI.gd — NO hay objetos 3D visibles aqui.
# ═══════════════════════════════════════════════════════════════════════

var active: bool = false
var target_position: Vector3 = Vector3.ZERO
var player: CharacterBody3D = null

# Optimización: Temporizador para no recalcular la ruta en cada fotograma
var path_update_timer: float = 0.0
const PATH_UPDATE_INTERVAL: float = 0.3 # 3 veces por segundo
var last_path: PackedVector3Array = PackedVector3Array()

@export var vertical_offset: float = 0.18

func _ready() -> void:
	# Buscar jugador
	player = get_parent() as CharacterBody3D
	if not player:
		player = get_tree().get_first_node_in_group("jugador")

# ─── API publica ──────────────────────────────────────────────────────
func set_destination(dest: Vector3) -> void:
	target_position = dest
	active  = true

func clear_route() -> void:
	active = false
	last_path = PackedVector3Array()

# ─── Physics process — solo calcula el path de navegacion ─────────────
func _physics_process(delta: float) -> void:
	if not player or not active:
		return

	var world_3d = player.get_world_3d()
	if not world_3d:
		return

	var map_rid = world_3d.navigation_map
	if not map_rid.is_valid():
		return

	# Posicion de inicio para el calculo del path
	var start_pos = player.global_position
	if player.get("_conduciendo") == true and is_instance_valid(player.get("_vehiculo_actual")):
		var veh = player.get("_vehiculo_actual")
		if veh is Node3D:
			start_pos = veh.global_position

	path_update_timer += delta

	if path_update_timer >= PATH_UPDATE_INTERVAL or last_path.is_empty():
		path_update_timer = 0.0
		last_path = calcular_ruta_inmediata(start_pos, target_position)

func calcular_ruta_inmediata(start_pos: Vector3, dest_pos: Vector3) -> PackedVector3Array:
	var ruta := PackedVector3Array()
	# 1. Priorizar red vial real (TrafficNetworkManager3D) para seguir las curvas de las carreteras
	var tree := get_tree()
	if tree:
		var tnm := tree.get_first_node_in_group("traffic_network_manager")
		if tnm and tnm.has_method("find_route_points"):
			ruta = tnm.call("find_route_points", start_pos, dest_pos)
	# 2. Fallback a RoadPoints conectados
	if ruta.size() < 2:
		ruta = _calcular_ruta_por_carreteras(start_pos, dest_pos)
	# 3. NavigationServer3D solo si devuelve un camino real (no línea recta de 2 puntos)
	if ruta.size() < 2:
		var world_3d := player.get_world_3d() if is_instance_valid(player) else get_world_3d()
		if world_3d:
			var map_rid := world_3d.navigation_map
			if map_rid.is_valid():
				var nav_path := NavigationServer3D.map_get_path(map_rid, start_pos, dest_pos, true)
				if nav_path.size() > 2:
					ruta = nav_path
	if ruta.size() < 2:
		ruta = PackedVector3Array([start_pos, dest_pos])
	return ruta

func _calcular_ruta_por_carreteras(start_pos: Vector3, dest_pos: Vector3) -> PackedVector3Array:
	var escena := get_tree().current_scene
	if not escena:
		return PackedVector3Array()
	var rps: Array[Node3D] = []
	for n in escena.find_children("*", "RoadPoint", true, false):
		if n is Node3D:
			rps.append(n)
	if rps.is_empty():
		return PackedVector3Array()

	var rp_inicio: Node3D = null
	var rp_fin: Node3D = null
	var d_ini := INF
	var d_fin := INF
	for rp in rps:
		var di := rp.global_position.distance_squared_to(start_pos)
		if di < d_ini:
			d_ini = di
			rp_inicio = rp
		var df := rp.global_position.distance_squared_to(dest_pos)
		if df < d_fin:
			d_fin = df
			rp_fin = rp
	if not rp_inicio or not rp_fin:
		return PackedVector3Array()

	# BFS sobre la red de RoadPoints conectados
	var cola: Array[Node3D] = [rp_inicio]
	var padre: Dictionary = {rp_inicio: null}
	var encontrado := false
	while not cola.is_empty():
		var act: Node3D = cola.pop_front()
		if act == rp_fin:
			encontrado = true
			break
		var vecinos: Array[Node3D] = []
		for prop in ["prior_pt_init", "next_pt_init"]:
			if prop in act:
				var np: NodePath = act.get(prop)
				if not np.is_empty():
					var v := act.get_node_or_null(np) as Node3D
					if v and rps.has(v):
						vecinos.append(v)
		for v in vecinos:
			if not padre.has(v):
				padre[v] = act
				cola.append(v)
	if not encontrado:
		return PackedVector3Array()

	var camino: Array[Vector3] = []
	var cur: Node3D = rp_fin
	while cur != null:
		camino.append(cur.global_position + Vector3(0.0, vertical_offset, 0.0))
		cur = padre[cur]
	camino.reverse()
	var out := PackedVector3Array()
	out.append(start_pos)
	for p in camino:
		out.append(p)
	out.append(dest_pos)
	return out
