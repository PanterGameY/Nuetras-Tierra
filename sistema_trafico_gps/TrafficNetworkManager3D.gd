extends Node3D
class_name TrafficNetworkManager3D

## ══════════════════════════════════════════════════════════════════════════════
##  TrafficNetworkManager3D.gd
##  Gestor Global de Red Vial de Tráfico IA, A* Pathfinding y Pool de Tráfico Denso.
##  Mantiene una flota densa y fluida sobre los Path3D mediante Object Pooling
##  y concentración inteligente por proximidad alrededor del jugador (240m).
## ══════════════════════════════════════════════════════════════════════════════

signal network_rebuilt()

const ESCENAS_DEFAULT: Array[String] = [
	"res://modelos3d/TraficoIA/Cascadia_IA/Cascadia_IA.tscn",
	"res://modelos3d/TraficoIA/T680_IA/T680_IA.tscn",
	"res://modelos3d/TraficoIA/Escenas_IA/Furgon1.tscn",
	"res://modelos3d/TraficoIA/Transit_IA.tscn",
]

@export_group("Configuración de Tráfico y Pool")
@export var auto_scan_children: bool = true
@export var spawn_traffic_on_start: bool = true
@export_range(6, 40, 1) var max_ai_vehicles: int = 16
@export var spawn_radius: float = 280.0
@export var despawn_radius: float = 400.0
@export var separacion_minima: float = 45.0
@export var intervalo_reciclaje: float = 2.0
@export var vehicle_scenes: Array[PackedScene] = []

var lanes: Array[TrafficLane3D] = []
var all_paths: Array[Path3D] = []
var intersections: Array[TrafficIntersection3D] = []

# A* Pathfinding para GPS
var _astar: AStar3D = AStar3D.new()
var _lane_to_id: Dictionary = {}
var _id_to_lane: Dictionary = {}
var _graph_built: bool = false

# Pool de Vehículos IA
var _pool_vehiculos: Array[Node3D] = []
var _pool_path_follows: Array[PathFollow3D] = []
var _pool_caminos_asignados: Array[Path3D] = []
var _cache_camino_cerrado: Dictionary = {}
var _cached_player: Node3D = null
var _timer_reciclaje: Timer = null
var _salidas_rotonda: Dictionary = {}
var _entradas_rotonda: Dictionary = {}
var _rotondas_cache: Array[Path3D] = []
var _salidas_calculadas: bool = false
var _intersecciones_editor: Array[Dictionary] = []
var _intersecciones_por_id: Dictionary = {}
var _in_degree_caminos: Dictionary = {}
var _tiempo_semaforo_global: float = 0.0
var trafico_habilitado: bool = true


func _ready() -> void:
	add_to_group("traffic_network_manager")
	if Engine.is_editor_hint():
		return

	var sm := get_node_or_null("/root/SettingsManager")
	if sm and "trafico_activo" in sm:
		trafico_habilitado = bool(sm.get("trafico_activo"))

	if auto_scan_children:
		scan_network_nodes()
	build_network_graph()

	if spawn_traffic_on_start and trafico_habilitado:
		call_deferred("_iniciar_pool_trafico")


func aplicar_estado_trafico(activo: bool) -> void:
	trafico_habilitado = activo
	if _timer_reciclaje and is_instance_valid(_timer_reciclaje):
		_timer_reciclaje.paused = not activo

	if not activo:
		_limpiar_pool_trafico()
		return

	if _pool_vehiculos.is_empty():
		if not all_paths.is_empty():
			call_deferred("_iniciar_pool_trafico")

func aplicar_densidad_trafico(densidad: int) -> void:
	var d := clampi(densidad, 0, 3)
	if d <= 0:
		aplicar_estado_trafico(false)
		return
	var nuevo_max := 8
	spawn_radius = 280.0
	despawn_radius = 400.0
	match d:
		1:
			nuevo_max = 4
		2:
			nuevo_max = 8
		3:
			nuevo_max = 12
	var sm := get_node_or_null("/root/SettingsManager")
	if sm and bool(sm.get("modo_bajo_ram")):
		nuevo_max = mini(nuevo_max, 4)
	if max_ai_vehicles != nuevo_max:
		max_ai_vehicles = nuevo_max
		if trafico_habilitado and not _pool_vehiculos.is_empty():
			_limpiar_pool_trafico()
			if not all_paths.is_empty():
				call_deferred("_iniciar_pool_trafico")


func _limpiar_pool_trafico() -> void:
	for v in _pool_vehiculos:
		if is_instance_valid(v):
			v.visible = false
			v.set_physics_process(false)
			v.queue_free()
	for pf in _pool_path_follows:
		if is_instance_valid(pf):
			pf.queue_free()
	_pool_vehiculos.clear()
	_pool_path_follows.clear()
	_pool_caminos_asignados.clear()


func scan_network_nodes() -> void:
	lanes.clear()
	all_paths.clear()
	intersections.clear()

	for child in get_children():
		_procesar_nodo_vial(child)

	# Si lanes está vacío pero all_paths tiene nodos, registrarlos
	if lanes.is_empty() and not all_paths.is_empty():
		for p in all_paths:
			var tl := p as TrafficLane3D
			if tl:
				lanes.append(tl)


func _procesar_nodo_vial(node: Node) -> void:
	if node is TrafficLane3D:
		if not lanes.has(node):
			lanes.append(node as TrafficLane3D)
		if not all_paths.has(node):
			all_paths.append(node as Path3D)
	elif node is Path3D:
		if (node as Path3D).curve != null and not all_paths.has(node):
			all_paths.append(node as Path3D)
	elif node is TrafficIntersection3D:
		if not intersections.has(node):
			intersections.append(node as TrafficIntersection3D)

	for sub in node.get_children():
		_procesar_nodo_vial(sub)


func build_network_graph() -> void:
	_astar.clear()
	_lane_to_id.clear()
	_id_to_lane.clear()
	_in_degree_caminos.clear()

	var id_counter = 0
	for lane in lanes:
		if not lane or not lane.is_active:
			continue
		_in_degree_caminos[lane] = 0

		var mid_point = lane.sample_point_at_distance(lane.get_total_length() * 0.5)
		_astar.add_point(id_counter, mid_point)
		_lane_to_id[lane] = id_counter
		_id_to_lane[id_counter] = lane
		id_counter += 1

	for lane in lanes:
		if not _lane_to_id.has(lane):
			continue
		var from_id = _lane_to_id[lane]

		for next_lane in lane.next_lanes:
			if _lane_to_id.has(next_lane):
				var to_id = _lane_to_id[next_lane]
				_astar.connect_points(from_id, to_id, false)
				_in_degree_caminos[next_lane] = int(_in_degree_caminos.get(next_lane, 0)) + 1

	_graph_built = true
	network_rebuilt.emit()


func configurar_intersecciones_editor(lista: Array[Dictionary]) -> void:
	_intersecciones_editor = lista.duplicate()
	_intersecciones_por_id.clear()
	for info in _intersecciones_editor:
		var cid := int(info.get("id", 0))
		if cid != 0:
			_intersecciones_por_id[cid] = info


# ══════════════════════════════════════════════════════════════════════════════
#  INICIALIZACIÓN Y POOL DE TRÁFICO DENSO SOBRE PATH3D
# ══════════════════════════════════════════════════════════════════════════════

func _iniciar_pool_trafico() -> void:
	var sm := get_node_or_null("/root/SettingsManager")
	if sm and "trafico_activo" in sm:
		trafico_habilitado = bool(sm.get("trafico_activo"))
	if not trafico_habilitado:
		return
	if all_paths.is_empty():
		scan_network_nodes()
	if all_paths.is_empty():
		push_warning("[TrafficNetworkManager3D] No se encontraron Path3D para el tráfico de IA.")
		return

	var escenas_disponibles := _obtener_escenas_validas()
	if escenas_disponibles.is_empty():
		push_warning("[TrafficNetworkManager3D] No se pudieron cargar escenas de vehículos.")
		return

	if not _pool_vehiculos.is_empty():
		_limpiar_pool_trafico()

	# Intentar detectar posición del jugador para poblar primero las vías cercanas
	var player := _find_player()
	var player_pos := player.global_position if player else Vector3.ZERO

	# Filtrar caminos válidos con longitud significativa (sin spawnear dentro de rotondas ni tramos cortos de cruce)
	var caminos_utilizables: Array[Path3D] = []
	for p in all_paths:
		if p != null and p.curve != null and p.curve.get_baked_length() > 14.0 and not _es_rotonda(p) and not bool(p.get_meta("es_interseccion", false)):
			caminos_utilizables.append(p)
	if caminos_utilizables.is_empty():
		for p in all_paths:
			if p != null and p.curve != null and p.curve.get_baked_length() > 8.0 and not _es_rotonda(p):
				caminos_utilizables.append(p)

	if caminos_utilizables.is_empty():
		return

	# Distribuir el pool de forma uniforme y aleatoria por TODA la red vial,
	# siempre fuera de la cámara y sin amontonarlos frente al jugador
	caminos_utilizables.shuffle()

	var flota_total := max_ai_vehicles
	if sm and sm.has_method("obtener_max_vehiculos_trafico"):
		flota_total = int(sm.call("obtener_max_vehiculos_trafico"))
		if flota_total <= 0:
			return
	elif OS.get_name() in ["Android", "iOS"]:
		flota_total = mini(flota_total, 8)

	var has_player := (player != null and is_instance_valid(player))
	var caminos_pool: Array[Path3D] = caminos_utilizables if not caminos_utilizables.is_empty() else all_paths
	print("[TrafficNetworkManager3D] Iniciando pool: player=%s pos=%s caminos=%d/%d" % [
		str(player.name) if has_player else "null",
		str(player_pos),
		caminos_pool.size(),
		all_paths.size()
	])

	for i in range(flota_total):
		# 1. Primero buscar un punto oculto fuera de cámara y lejos del jugador/otros vehículos (>= 120m)
		var spawn_info := _buscar_punto_spawn_oculto(caminos_pool, player_pos, has_player, 120.0, false)
		if spawn_info.is_empty():
			# 2. En mapas compactos, intentar más cerca pero aún fuera de cámara (>= 65m)
			spawn_info = _buscar_punto_spawn_oculto(caminos_pool, player_pos, has_player, 65.0, false)
		if spawn_info.is_empty():
			# 3. Respaldo SOLO en carga inicial: lejos del jugador (>= 95m) y sin superponerse, para no dejar el mapa vacío
			spawn_info = _buscar_punto_spawn_oculto(caminos_pool, player_pos, has_player, 95.0, true)
		if spawn_info.is_empty():
			continue

		var camino: Path3D = spawn_info["camino"]
		var base_prog: float = float(spawn_info["prog"])
		var escena: PackedScene = escenas_disponibles[i % escenas_disponibles.size()]
		var inst = escena.instantiate()
		var vehiculo := inst as VehiculoTraficoIA

		if vehiculo == null:
			push_error("[TrafficNetworkManager3D] La escena '%s' no hereda VehiculoTraficoIA; se descarta para evitar cuerpos sin física en (0,0,0)." % escena.resource_path)
			if inst != null:
				inst.queue_free()
			continue

		var pf := PathFollow3D.new()
		pf.loop = false
		pf.rotation_mode = PathFollow3D.ROTATION_NONE
		camino.add_child(pf)
		pf.progress = base_prog
		pf.add_child(vehiculo)

		vehiculo.position = Vector3(0.0, vehiculo.offset_y, 0.0)
		vehiculo.velocidad_actual = vehiculo.velocidad_crucero * randf_range(0.9, 1.15)
		vehiculo.path_follow = pf
		vehiculo.network_manager = self
		vehiculo._cruzando_interseccion = false
		vehiculo._cruce_camino_destino = null
		_alinear_vehiculo_a_camino(vehiculo, camino, base_prog)
		vehiculo.visible = true
		vehiculo.set_physics_process(true)
		vehiculo.aplicar_apariencia_aleatoria()
		vehiculo._actualizar_contacto_suelo(1.0)

		_pool_vehiculos.append(vehiculo)
		_pool_path_follows.append(pf)
		_pool_caminos_asignados.append(camino)
		print("[TrafficNetworkManager3D] Spawn #%d: %s en %s (prog=%.1f, pos=%s)" % [_pool_vehiculos.size(), vehiculo.name, camino.name, base_prog, str(vehiculo.global_position)])

	print("[TrafficNetworkManager3D] Pool de tráfico denso creado: %d vehículos en %d caminos." % [_pool_vehiculos.size(), caminos_utilizables.size()])

	# Iniciar temporizador de reciclaje por proximidad para mantener densidad continua
	if _timer_reciclaje == null:
		_timer_reciclaje = Timer.new()
		_timer_reciclaje.wait_time = intervalo_reciclaje
		_timer_reciclaje.autostart = true
		_timer_reciclaje.timeout.connect(_actualizar_proximidad_pool)
		add_child(_timer_reciclaje)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not trafico_habilitado or _pool_vehiculos.is_empty():
		return

	_tiempo_semaforo_global += delta
	if not _salidas_calculadas:
		_inicializar_salidas_rotonda()

	var ahora := Time.get_ticks_msec() * 0.001
	var player := _find_player()
	var player_pos: Vector3 = player.global_position if player != null and is_instance_valid(player) else Vector3.ZERO
	var has_player: bool = player != null and is_instance_valid(player)

	var actualizar_lideres_frame := (Engine.get_physics_frames() % 2 == 0)

	# Agrupar vehículos válidos por camino
	var por_camino: Dictionary = {}
	for i in range(_pool_vehiculos.size()):
		var veh := _pool_vehiculos[i] as VehiculoTraficoIA
		var pf := _pool_path_follows[i]
		if not is_instance_valid(veh) or not is_instance_valid(pf) or not veh.visible:
			continue

		# Actualizar distancia al jugador para el sistema de LOD de alto rendimiento
		if has_player:
			veh.distancia_al_jugador = veh.global_position.distance_to(player_pos)
		else:
			veh.distancia_al_jugador = 20.0

		var camino: Path3D = pf.get_parent() as Path3D
		if camino == null or camino.curve == null:
			continue

		# Salida natural de rotondas hacia carreteras conectadas (nunca fuera de la vía)
		if _salidas_rotonda.has(camino) and not veh._cruzando_interseccion:
			var salidas: Array = _salidas_rotonda[camino]
			if not salidas.is_empty() and ahora >= float(veh.get_meta("rotonda_cd", 0.0)):
				for s in salidas:
					if absf(pf.progress - float(s["offset"])) <= 3.5:
						veh.set_meta("rotonda_cd", ahora + 3.5)
						if randf() < 0.55:
							var p_sal: Path3D = s["path"]
							var off_sal: float = float(s["offset_salida"])
							var pt_sal: Vector3 = s["pt_salida"]
							if not _espacio_libre_entrada_rotonda(p_sal, pt_sal, 7.5, veh):
								break
							if veh.global_position.distance_to(pt_sal) > 3.5 and veh.has_method("iniciar_cruce_interseccion"):
								veh.iniciar_cruce_interseccion(p_sal, off_sal, pt_sal)
							else:
								finalizar_cruce_camino(veh, p_sal, off_sal)
							break

		if not actualizar_lideres_frame:
			continue

		# Los vehículos que están cruzando una intersección se excluyen solo cuando ya se alejaron del empalme
		if veh._cruzando_interseccion:
			if veh._tiempo_en_cruce > 0.6:
				veh.distancia_lider = INF
				continue

		if not por_camino.has(camino):
			por_camino[camino] = []
		por_camino[camino].append({"veh": veh, "pf": pf, "prog": pf.progress})

	# Actualizar planificación y cruces CADA frame físico para evitar demoras de decisión en intersecciones
	if not _pool_vehiculos.is_empty():
		_actualizar_planificacion_y_cruces_editor(delta, ahora)

	if not actualizar_lideres_frame:
		return

	# Calcular hueco hacia el líder precedente mediante ordenamiento O(N log N)
	for camino in por_camino.keys():
		var lista: Array = por_camino[camino]
		var c_len: float = (camino as Path3D).curve.get_baked_length()
		var n_veh: int = lista.size()
		if c_len <= 0.0 or n_veh == 0:
			continue

		var es_cerrado: bool
		if _cache_camino_cerrado.has(camino):
			es_cerrado = bool(_cache_camino_cerrado[camino])
		else:
			var curva := (camino as Path3D).curve
			es_cerrado = curva.sample_baked(0.0).distance_to(curva.sample_baked(c_len)) < 15.0
			_cache_camino_cerrado[camino] = es_cerrado

		if n_veh == 1:
			lista[0]["veh"].distancia_lider = INF
		else:
			# Ordenar vehículos por progreso longitudinal
			lista.sort_custom(func(a, b): return a["prog"] < b["prog"])

			for idx in range(n_veh):
				var item: Dictionary = lista[idx]
				var veh: VehiculoTraficoIA = item["veh"]
				var pf: PathFollow3D = item["pf"]
				var prog: float = item["prog"]
				var menor_gap: float = INF

				for other_idx in range(n_veh):
					if other_idx == idx:
						continue
					var otro: Dictionary = lista[other_idx]
					var otro_veh: VehiculoTraficoIA = otro["veh"]
					var otro_pf: PathFollow3D = otro["pf"]

					# Ignorar vehículos en sentido contrario
					if otro_veh.sentido != veh.sentido:
						continue

					# Si los dos vehículos están en carriles distintos (desfase lateral diff > 1.8m), no se bloquean
					if absf(veh._desfase_lateral_actual - otro_veh._desfase_lateral_actual) > 1.8:
						continue

					var otro_prog: float = otro["prog"]
					var dist_adelante: float
					if es_cerrado:
						dist_adelante = fposmod((otro_prog - prog) * float(veh.sentido), c_len)
					else:
						dist_adelante = (otro_prog - prog) * float(veh.sentido)
						# Anti-fusión: si dos vehículos quedaron exactamente superpuestos, solo el de menor ID frena y el otro avanza para separarse
						if absf(dist_adelante) < 1.5 and veh.get_instance_id() > otro_veh.get_instance_id():
							continue
						if dist_adelante <= 0.0:
							continue

					# Solo considerar líder hacia adelante en la dirección del flujo de la vía
					var max_rango_lider := minf(c_len * 0.45, 60.0) if es_cerrado else 60.0
					if dist_adelante < max_rango_lider:
						var mitad_muras: float = (veh.longitud_vehiculo * 0.5 + otro_veh.longitud_vehiculo * 0.5)
						var gap: float = maxf(dist_adelante - mitad_muras, 0.0)
						if gap < menor_gap:
							menor_gap = gap

				# Continuidad entre Path3D conectados: detectar vehículo detenido al inicio del siguiente carril
				if not es_cerrado and veh.sentido >= 0 and is_instance_valid(veh._camino_siguiente_planificado) and por_camino.has(veh._camino_siguiente_planificado):
					var dist_fin_veh := c_len - prog
					if dist_fin_veh >= 0.0 and dist_fin_veh <= 30.0:
						var lista_sig: Array = por_camino[veh._camino_siguiente_planificado]
						for sig_item in lista_sig:
							var sig_veh: VehiculoTraficoIA = sig_item["veh"]
							if sig_veh == veh or sig_veh.sentido < 0:
								continue
							var sig_prog: float = sig_item["prog"]
							if sig_prog <= 28.0:
								var dist_total := dist_fin_veh + sig_prog
								var mitad_sig := (veh.longitud_vehiculo * 0.5 + sig_veh.longitud_vehiculo * 0.5)
								var gap_sig := maxf(dist_total - mitad_sig, 0.0)
								if gap_sig < menor_gap:
									menor_gap = gap_sig

				veh.distancia_lider = menor_gap

		# Ceda el paso al aproximarse a una rotonda ocupada (prelación de quien ya circula dentro)
		var info_entrada: Dictionary = _entradas_rotonda.get(camino, {})
		var lider_cediendo_rotonda: bool = false
		if not info_entrada.is_empty():
			var rotonda_dest: Path3D = info_entrada["rotonda"]
			var pt_ent: Vector3 = info_entrada["pt_entrada"]
			for item_e in lista:
				var veh_e: VehiculoTraficoIA = item_e["veh"]
				if veh_e._cruzando_interseccion or veh_e.sentido < 0:
					continue
				var dist_fin: float = c_len - float(item_e["prog"])
				if dist_fin >= -1.0 and dist_fin <= 6.0:
					if not _espacio_libre_entrada_rotonda(rotonda_dest, pt_ent, 7.5, veh_e):
						var hueco_ceda := maxf(dist_fin - 0.2, 0.2)
						veh_e.distancia_lider = minf(veh_e.distancia_lider, hueco_ceda)
						lider_cediendo_rotonda = true

		# Desbloqueo prioritario de cabeza de fila solo si NO tiene semáforo ni obstáculo físico real detectado
		if not es_cerrado and n_veh >= 2 and not lider_cediendo_rotonda:
			var lider_grupo: VehiculoTraficoIA = lista[n_veh - 1]["veh"]
			var todos_detenidos := true
			for item_v in lista:
				if item_v["veh"].velocidad_actual > 1.2:
					todos_detenidos = false
					break
			if todos_detenidos and is_instance_valid(lider_grupo) and not lider_grupo.frenar_por_semaforo and lider_grupo._ultimo_col_ray == null:
				lider_grupo.distancia_lider = INF

	# (ya se ejecuta cada frame físico antes del early-return de actualizar_lideres_frame)
	pass


func _actualizar_planificacion_y_cruces_editor(delta: float, ahora: float) -> void:
	for i in range(_pool_vehiculos.size()):
		var veh := _pool_vehiculos[i] as VehiculoTraficoIA
		var pf := _pool_path_follows[i]
		if not is_instance_valid(veh) or not is_instance_valid(pf) or not veh.visible or veh._cruzando_interseccion:
			continue

		var camino := pf.get_parent() as Path3D
		if not is_instance_valid(camino) or camino.curve == null:
			continue
		var c_len := camino.curve.get_baked_length()
		if c_len <= 1.0:
			continue

		var dist_fin := (c_len - pf.progress) if veh.sentido >= 0 else pf.progress
		# 1. Pre-planificar el siguiente carril a <= 38 m del empalme para curvas continuas y direccionales
		if dist_fin <= 38.0 and not _es_rotonda(camino):
			if not is_instance_valid(veh._camino_siguiente_planificado) or veh._camino_siguiente_planificado == camino:
				var eleg := _elegir_siguiente_camino_para(veh, camino, c_len)
				veh._camino_siguiente_planificado = eleg
				# Activar direccional anticipada si la vía siguiente gira hacia izquierda o derecha
				if is_instance_valid(eleg) and eleg.curve != null and eleg.curve.get_baked_length() > 3.0:
					var p0 := camino.to_global(camino.curve.sample_baked(maxf(c_len - 3.0, 0.0)))
					var p1 := camino.to_global(camino.curve.sample_baked(c_len))
					var dir_a := (p1 - p0)
					dir_a.y = 0.0
					var q0 := eleg.to_global(eleg.curve.sample_baked(0.0))
					var q1 := eleg.to_global(eleg.curve.sample_baked(eleg.curve.get_baked_length() * 0.6))
					var dir_b := (q1 - q0)
					dir_b.y = 0.0
					if dir_a.length_squared() > 0.01 and dir_b.length_squared() > 0.01:
						var ang := dir_a.normalized().signed_angle_to(dir_b.normalized(), Vector3.UP)
						if ang > deg_to_rad(18.0):
							veh.luces_direccional_izq = true
							veh.luces_direccional_der = false
							veh._timer_direccional_giro = 3.2
						elif ang < -deg_to_rad(18.0):
							veh.luces_direccional_der = true
							veh.luces_direccional_izq = false
							veh._timer_direccional_giro = 3.2

		# 2. Control de semáforos, PARE, Ceda el Paso y prioridad de paso por ramal en intersecciones
		if _intersecciones_por_id.is_empty():
			continue

		var prox := veh._camino_siguiente_planificado as TrafficLane3D
		if is_instance_valid(prox) and bool(prox.get_meta("es_interseccion", false)) and not bool(camino.get_meta("es_interseccion", false)):
			if dist_fin <= 8.5 and dist_fin >= -1.0:
				var cid := int(prox.get_meta("cruce_id", 0))
				var modo := str(prox.get_meta("prioridad_brazo", prox.get_meta("control_trafico", "semaforo")))
				if modo == "libre":
					modo = "prioridad"
				var arm_dir: Vector2 = prox.get_meta("arm_dir", Vector2.RIGHT)
				var debe_parar := false

				if modo == "semaforo":
					debe_parar = not _semaforo_en_verde(cid, arm_dir)
				elif modo == "pare":
					var t_pare := float(veh.get_meta("pare_timer_%d" % cid, 0.0))
					if veh.velocidad_actual < 0.8:
						t_pare += delta
						veh.set_meta("pare_timer_%d" % cid, t_pare)
					if t_pare < 0.20:
						debe_parar = true
					elif _hay_trafico_prioritario_aproximandose(cid, arm_dir, veh):
						debe_parar = true
				elif modo == "ceda":
					if _hay_trafico_prioritario_aproximandose(cid, arm_dir, veh):
						debe_parar = true

				if not debe_parar and _hay_conflicto_en_interseccion(cid, prox, veh, ahora):
					debe_parar = true

				# Anti-deadlock ágil en cruces: si lleva > 2.0s bloqueado en PARE/Ceda/conflicto, liberar paso
				if debe_parar and modo != "semaforo":
					var t_wait := float(veh.get_meta("cruce_wait_%d" % cid, 0.0)) + delta
					veh.set_meta("cruce_wait_%d" % cid, t_wait)
					if t_wait > 2.0:
						debe_parar = false
						veh.set_meta("cruce_wait_%d" % cid, 0.0)
				elif not debe_parar and veh.has_meta("cruce_wait_%d" % cid):
					veh.remove_meta("cruce_wait_%d" % cid)

				veh.frenar_por_semaforo = debe_parar
				continue

		if bool(camino.get_meta("es_interseccion", false)):
			var cid_act := int(camino.get_meta("cruce_id", 0))
			if veh.has_meta("pare_timer_%d" % cid_act):
				veh.remove_meta("pare_timer_%d" % cid_act)
			# Desbloqueo anti-superposición en cruces: si otro vehículo quedó montado encima (< 5.5m),
			# el de mayor ID continúa avanzando para despejar el cruce de inmediato
			if veh.velocidad_actual < 0.8:
				for j in range(_pool_vehiculos.size()):
					var o_v := _pool_vehiculos[j] as VehiculoTraficoIA
					if not is_instance_valid(o_v) or o_v == veh or not o_v.visible:
						continue
					if veh.global_position.distance_squared_to(o_v.global_position) < 30.25: # < 5.5m
						if veh.get_instance_id() > o_v.get_instance_id():
							veh.frenar_por_semaforo = false
							veh.distancia_lider = INF
							veh._en_choque = false
							veh._tiempo_detenido = 0.0
							break
		if veh.frenar_por_semaforo and not bool(camino.get_meta("es_interseccion", false)):
			veh.frenar_por_semaforo = false


func _hay_trafico_prioritario_aproximandose(cruce_id: int, mi_arm_dir: Vector2, veh: VehiculoTraficoIA) -> bool:
	for i in range(_pool_vehiculos.size()):
		var otro := _pool_vehiculos[i] as VehiculoTraficoIA
		var otro_pf := _pool_path_follows[i]
		if not is_instance_valid(otro) or not is_instance_valid(otro_pf) or otro == veh or not otro.visible:
			continue
		var o_prox := otro._camino_siguiente_planificado as TrafficLane3D
		if not is_instance_valid(o_prox) or not bool(o_prox.get_meta("es_interseccion", false)):
			continue
		if int(o_prox.get_meta("cruce_id", 0)) != cruce_id:
			continue
		var o_arm: Vector2 = o_prox.get_meta("arm_dir", Vector2.RIGHT)
		if mi_arm_dir.dot(o_arm) > 0.85:
			continue # Mismo ramal de entrada: lo gestiona distancia_lider
		var o_prio := str(o_prox.get_meta("prioridad_brazo", o_prox.get_meta("control_trafico", "semaforo")))
		if o_prio != "prioridad" and o_prio != "libre":
			continue
		var o_cam := otro_pf.get_parent() as Path3D
		if not is_instance_valid(o_cam) or o_cam.curve == null or bool(o_cam.get_meta("es_interseccion", false)):
			continue
		var o_len := o_cam.curve.get_baked_length()
		var o_dist := (o_len - otro_pf.progress) if otro.sentido >= 0 else otro_pf.progress
		if o_dist >= -1.0 and o_dist <= 16.0 and otro.velocidad_actual >= 0.8:
			return true
	return false


func _semaforo_en_verde(cruce_id: int, arm_dir: Vector2) -> bool:
	var fase_offset := float(cruce_id % 17) * 0.45
	var ciclo := fposmod(_tiempo_semaforo_global + fase_offset, 7.5)
	# Ciclo rápido 7.5s: 0.0..3.4 Grupo A, 3.4..3.75 todo rojo (0.35s), 3.75..7.15 Grupo B, 7.15..7.5 todo rojo (0.35s)
	var grupo_activo := -1
	if ciclo < 3.4:
		grupo_activo = 0
	elif ciclo >= 3.75 and ciclo < 7.15:
		grupo_activo = 1
	else:
		return false

	var grupo_brazo := 0 if absf(arm_dir.x) <= absf(arm_dir.y) else 1
	return grupo_brazo == grupo_activo


func _hay_conflicto_en_interseccion(cruce_id: int, prox_lane: TrafficLane3D, veh: VehiculoTraficoIA, _ahora: float) -> bool:
	if not is_instance_valid(prox_lane) or prox_lane.curve == null:
		return false
	var prox_len := prox_lane.curve.get_baked_length()
	var p0 := prox_lane.to_global(prox_lane.curve.sample_baked(0.0))
	var p_mid := prox_lane.to_global(prox_lane.curve.sample_baked(prox_len * 0.5))
	var p1 := prox_lane.to_global(prox_lane.curve.sample_baked(prox_len))
	var mi_dir := (p1 - p0)
	mi_dir.y = 0.0
	if mi_dir.length_squared() < 0.01:
		return false
	mi_dir = mi_dir.normalized()

	for i in range(_pool_vehiculos.size()):
		var otro := _pool_vehiculos[i] as VehiculoTraficoIA
		var otro_pf := _pool_path_follows[i]
		if not is_instance_valid(otro) or not is_instance_valid(otro_pf) or otro == veh or not otro.visible:
			continue
		var o_cam := otro_pf.get_parent() as Path3D
		if not is_instance_valid(o_cam) or not bool(o_cam.get_meta("es_interseccion", false)):
			continue
		if int(o_cam.get_meta("cruce_id", 0)) != cruce_id or o_cam == prox_lane:
			continue
		var o_fwd := -otro.global_transform.basis.z
		o_fwd.y = 0.0
		if o_fwd.length_squared() > 0.01 and mi_dir.dot(o_fwd.normalized()) > 0.72:
			continue
		var rel_o := otro.global_position - p0
		rel_o.y = 0.0
		var rel_mid := otro.global_position - p_mid
		rel_mid.y = 0.0
		if rel_mid.length() < 8.5:
			return true
		if rel_o.length() < 8.5 and not (rel_o.length() > 4.5 and rel_o.dot(mi_dir) > 0.0):
			return true
	return false


func _elegir_siguiente_camino_para(veh: VehiculoTraficoIA, camino_actual: Path3D, c_len: float) -> Path3D:
	var tl := camino_actual as TrafficLane3D
	if tl != null and not tl.next_lanes.is_empty():
		var candidatos: Array[TrafficLane3D] = []
		for nxt in tl.next_lanes:
			if is_instance_valid(nxt) and nxt.is_active and nxt.curve != null:
				candidatos.append(nxt)
		if not candidatos.is_empty():
			return candidatos.pick_random()

	var pt_fin := camino_actual.to_global(camino_actual.curve.sample_baked(c_len if veh.sentido >= 0 else 0.0))
	var pt_antes := camino_actual.to_global(camino_actual.curve.sample_baked(clampf((c_len - 3.0) if veh.sentido >= 0 else 3.0, 0.0, c_len)))
	var dir_salida := (pt_fin - pt_antes)
	dir_salida.y = 0.0
	if dir_salida.length_squared() < 0.001:
		return null
	dir_salida = dir_salida.normalized()

	var mejor: Path3D = null
	var menor_score := INF
	for p in all_paths:
		if not is_instance_valid(p) or p == camino_actual or p.curve == null or not p.is_inside_tree():
			continue
		if _es_rotonda(p):
			continue
		var p_len := p.curve.get_baked_length()
		if p_len < 3.0:
			continue
		var pt_ini := p.to_global(p.curve.sample_baked(0.0))
		var d_ini := pt_fin.distance_to(pt_ini)
		if d_ini > 3.2:
			continue
		var pt_fwd := p.to_global(p.curve.sample_baked(minf(2.5, p_len)))
		var dir_p := (pt_fwd - pt_ini)
		dir_p.y = 0.0
		if dir_p.length_squared() > 0.001 and dir_salida.dot(dir_p.normalized()) >= 0.45:
			if d_ini < menor_score:
				menor_score = d_ini
				mejor = p
	return mejor


## Indica si hay un vehículo detenido/frenando o el jugador bloqueando la vía delante de `veh`
func hay_vehiculo_detenido_o_bloqueo_adelante(veh: VehiculoTraficoIA, max_dist: float = 55.0) -> bool:
	if not is_instance_valid(veh):
		return false

	var dir_veh: Vector3 = -veh.global_transform.basis.z
	dir_veh.y = 0.0
	if dir_veh.length_squared() > 0.001:
		dir_veh = dir_veh.normalized()

	# 1. Revisar si el jugador o su vehículo conducido están bloqueando por delante
	var player := _find_player()
	if player != null and is_instance_valid(player):
		var rel_p: Vector3 = player.global_position - veh.global_position
		rel_p.y = 0.0
		var d_p: float = rel_p.length()
		if d_p > 0.1 and d_p <= max_dist and dir_veh.length_squared() > 0.5:
			var fwd_p: float = rel_p.dot(dir_veh)
			var lat_p: float = absf(rel_p.cross(dir_veh).y)
			if fwd_p > 0.0 and lat_p <= 5.0:
				return true

	var idx := _pool_vehiculos.find(veh)
	if idx == -1 or idx >= _pool_path_follows.size():
		return false
	var pf := _pool_path_follows[idx]
	if not is_instance_valid(pf):
		return false
	var camino := pf.get_parent() as Path3D
	if camino == null or camino.curve == null:
		return false

	var c_len := camino.curve.get_baked_length()
	var es_cerrado := c_len > 0.0 and camino.curve.sample_baked(0.0).distance_to(camino.curve.sample_baked(c_len)) < 15.0
	var prog := pf.progress

	for i in range(_pool_vehiculos.size()):
		var otro := _pool_vehiculos[i] as VehiculoTraficoIA
		if not is_instance_valid(otro) or otro == veh or not otro.visible:
			continue
		var otro_pf := _pool_path_follows[i]
		if not is_instance_valid(otro_pf) or otro_pf.get_parent() != camino:
			continue
		if otro.sentido != veh.sentido:
			continue
		if absf(veh._desfase_lateral_actual - otro._desfase_lateral_actual) > 2.2:
			continue

		var dist_adelante: float
		if es_cerrado:
			dist_adelante = fposmod((otro_pf.progress - prog) * float(veh.sentido), c_len)
		else:
			dist_adelante = (otro_pf.progress - prog) * float(veh.sentido)
			if dist_adelante <= 0.0:
				continue

		if dist_adelante <= max_dist:
			if otro.velocidad_actual < 4.5 or otro.luces_stop or otro._tiempo_detenido > 0.1 or otro.frenar_por_semaforo or otro._es_jugador_o_camion_jugador(otro._ultimo_col_ray):
				return true

	return false


func _punto_sobre_asfalto(space: PhysicsDirectSpaceState3D, pt: Vector3) -> bool:
	if space == null:
		return true
	var q := PhysicsRayQueryParameters3D.create(pt + Vector3(0.0, 4.0, 0.0), pt - Vector3(0.0, 4.0, 0.0), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	var col_obj: Object = hit["collider"]
	var col_name: String = str(col_obj.get_parent().name).to_lower() if (col_obj is Node and col_obj.get_parent()) else str(col_obj).to_lower()
	return col_name.contains("carretera") or col_name.contains("asfalto") or col_name.contains("calle") or col_name.contains("rotonda") or col_name.contains("trocha")


func carril_paralelo_despejado(cam: Path3D, offset_p: float, ignorar_veh: VehiculoTraficoIA) -> bool:
	if not is_instance_valid(cam) or cam.curve == null:
		return false
	var c_len := cam.curve.get_baked_length()
	var es_cerrado := _es_rotonda(cam) or cam.curve.sample_baked(0.0).distance_to(cam.curve.sample_baked(c_len)) < 15.0
	var pt_ref := cam.to_global(cam.curve.sample_baked(offset_p))
	var pt_ref_fwd := cam.to_global(cam.curve.sample_baked(minf(offset_p + 4.0, c_len)))
	var dir_cam := pt_ref_fwd - pt_ref
	dir_cam.y = 0.0
	dir_cam = dir_cam.normalized() if dir_cam.length_squared() > 0.001 else Vector3.FORWARD

	# Solo bloquear el carril paralelo si el jugador o su vehículo ocupan físicamente ese corredor o tocan el coche
	var player := _find_player()
	if player != null and is_instance_valid(player):
		var objetivos_pl: Array[Node3D] = [player]
		var p_veh = player.get("_vehiculo_actual")
		if p_veh is Node3D and is_instance_valid(p_veh):
			objetivos_pl.append(p_veh as Node3D)
		for obj_pl in objetivos_pl:
			if is_instance_valid(ignorar_veh) and obj_pl.global_position.distance_to(ignorar_veh.global_position) < 5.5:
				return false
			var rel_pl := obj_pl.global_position - pt_ref
			rel_pl.y = 0.0
			var fwd_pl := rel_pl.dot(dir_cam)
			var lat_pl := absf(rel_pl.cross(dir_cam).y)
			if fwd_pl >= -10.0 and fwd_pl <= 38.0 and lat_pl <= 3.6:
				return false

	for i in range(_pool_vehiculos.size()):
		var v := _pool_vehiculos[i] as VehiculoTraficoIA
		var pf := _pool_path_follows[i]
		if not is_instance_valid(v) or not is_instance_valid(pf) or not v.visible or v == ignorar_veh:
			continue
		var en_cam: bool = (pf.get_parent() == cam or v._cruce_camino_destino == cam)
		var reservando_cam: bool = (v._carril_destino_cambio == cam and (v._estado_carril == VehiculoTraficoIA.EstadoCarril.PREPARANDO_CAMBIO or v._estado_carril == VehiculoTraficoIA.EstadoCarril.CAMBIANDO))
		if not en_cam and not reservando_cam:
			continue
		var v_off: float = pf.progress if pf.get_parent() == cam else cam.curve.get_closest_offset(cam.to_local(v.global_position))
		var diff_signed: float = v_off - offset_p
		if es_cerrado and c_len > 0.0:
			diff_signed = fposmod(diff_signed + c_len * 0.5, c_len) - c_len * 0.5
		if diff_signed >= -20.0 and diff_signed <= 38.0:
			return false
	return true


func completar_cambio_carril_a_camino(veh: VehiculoTraficoIA, camino_dest: Path3D) -> bool:
	if not is_instance_valid(veh) or not is_instance_valid(camino_dest) or camino_dest.curve == null:
		return false
	var idx := _pool_vehiculos.find(veh)
	if idx == -1 or idx >= _pool_path_follows.size():
		return false
	var pf := _pool_path_follows[idx]
	if not is_instance_valid(pf):
		return false

	var pos_mundo := veh.global_position
	var rot_mundo := veh.global_transform.basis
	var nuevo_offset := camino_dest.curve.get_closest_offset(camino_dest.to_local(pos_mundo))

	if pf.get_parent() != camino_dest:
		pf.reparent(camino_dest, false)
	_pool_caminos_asignados[idx] = camino_dest
	pf.h_offset = 0.0
	pf.progress = nuevo_offset
	veh.sentido = 1
	veh.position = Vector3(0.0, veh.position.y, 0.0)
	veh.global_transform.basis = rot_mundo
	return true


## Determina si existe un carril paralelo contiguo en la misma dirección hacia donde se puede adelantar
func obtener_info_carril_paralelo(camino_origen: Path3D, pos_global: Vector3, dir_adelante: Vector3, ignorar_veh: VehiculoTraficoIA = null, solo_lado: float = 0.0) -> Dictionary:
	var mejor_candidato: Dictionary = {"encontrado": false}
	var menor_dist: float = INF

	var mundo := get_world_3d()
	var space: PhysicsDirectSpaceState3D = mundo.direct_space_state if mundo else null

	for p in all_paths:
		if not is_instance_valid(p) or p == camino_origen or p.curve == null or not p.is_inside_tree() or _es_rotonda(p):
			continue

		var c_len := p.curve.get_baked_length()
		if c_len < 35.0:
			continue
		# Descarte rápido por bounding esférico antes de llamar get_closest_offset() (ahorra CPU en redes grandes)
		var pt_mid := p.to_global(p.curve.sample_baked(c_len * 0.5))
		var radio_max_p := c_len * 0.55 + 10.0
		if pt_mid.distance_squared_to(pos_global) > radio_max_p * radio_max_p:
			continue

		var loc := p.to_local(pos_global)
		var offset_p := p.curve.get_closest_offset(loc)
		if c_len - offset_p < 35.0:
			continue
		var pt_p := p.to_global(p.curve.sample_baked(offset_p))
		var d_3d := pos_global.distance_to(pt_p)

		# Un carril paralelo contiguo en la red vial típicamente se encuentra entre 2.5m y 6.8m
		if d_3d >= 2.5 and d_3d <= 6.8 and d_3d < menor_dist:
			var off_adelante := minf(offset_p + 4.0, c_len)
			var pt_adelante := p.to_global(p.curve.sample_baked(off_adelante))
			var dir_p := (pt_adelante - pt_p).normalized()
			var dot_val := dir_adelante.dot(dir_p)

			if dot_val > 0.88 and carril_paralelo_despejado(p, offset_p, ignorar_veh):
				var to_other := (pt_p - pos_global)
				var cross_y := dir_adelante.cross(to_other).y
				# En Godot, cross(forward, right).y < 0; si cross_y > 0 está a la izquierda
				var lado: float = -1.0 if cross_y > 0.0 else 1.0 # -1 izquierda, +1 derecha
				if solo_lado != 0.0 and signf(lado) != signf(solo_lado):
					continue

				# Verificar que tanto el punto destino como 18m más adelante pisen asfalto real (nunca acera ni muro)
				var pt_p_fwd := p.to_global(p.curve.sample_baked(minf(offset_p + 18.0, c_len)))
				if not _punto_sobre_asfalto(space, pt_p) or not _punto_sobre_asfalto(space, pt_p_fwd):
					continue

				menor_dist = d_3d
				mejor_candidato = {
					"encontrado": true,
					"path": p,
					"offset": offset_p,
					"distancia": d_3d,
					"lado": lado,
					"punto": pt_p
				}

	return mejor_candidato


func _obtener_escenas_validas() -> Array[PackedScene]:
	var resultado: Array[PackedScene] = []
	for sc in vehicle_scenes:
		if sc != null:
			resultado.append(sc)

	if resultado.is_empty():
		for ruta in ESCENAS_DEFAULT:
			if ResourceLoader.exists(ruta):
				var cargada = load(ruta) as PackedScene
				if cargada != null:
					resultado.append(cargada)

	return resultado


func _actualizar_proximidad_pool() -> void:
	if not trafico_habilitado or _pool_vehiculos.is_empty():
		return

	var player := _find_player()
	if player == null or not is_instance_valid(player):
		return

	var player_pos := player.global_position
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var despawn_sq := despawn_radius * despawn_radius
	var despawn_forzado_sq := (despawn_radius * 1.35) * (despawn_radius * 1.35)

	# Identificar caminos dentro del anillo de spawn/persistencia
	var caminos_cercanos: Array[Path3D] = []
	var radio_caminos_sq := despawn_radius * despawn_radius
	for p in all_paths:
		if is_instance_valid(p) and p.curve != null:
			var loc := p.to_local(player_pos)
			var nearest_off := p.curve.get_closest_offset(loc)
			var pt_world := p.to_global(p.curve.sample_baked(nearest_off))
			if player_pos.distance_squared_to(pt_world) <= radio_caminos_sq:
				caminos_cercanos.append(p)

	if caminos_cercanos.is_empty():
		return

	for i in range(_pool_vehiculos.size()):
		var veh := _pool_vehiculos[i]
		var pf := _pool_path_follows[i]
		if not is_instance_valid(veh) or not is_instance_valid(pf):
			continue

		# Nunca reciclar ni desaparecer vehículos que estén dentro de una rotonda o cruzándola
		if _vehiculo_en_rotonda(veh as VehiculoTraficoIA, pf):
			continue

		var dist_sq := player_pos.distance_squared_to(veh.global_position)
		# Mantener SIEMPRE todo vehículo dentro del rango persistente (ej. 400m)
		if dist_sq <= despawn_sq:
			continue

		# Más allá de 400m: solo reciclar si está fuera de la cámara (o superó el límite duro 1.35x = 540m)
		var en_vista := (cam != null and is_instance_valid(cam) and cam.is_position_in_frustum(veh.global_position + Vector3.UP))
		if en_vista and dist_sq < despawn_forzado_sq:
			continue

		var spawn_info := _buscar_punto_spawn_oculto(caminos_cercanos, player_pos, true, 160.0)
		if not spawn_info.is_empty():
			var nuevo_camino: Path3D = spawn_info["camino"]
			var nuevo_prog: float = spawn_info["prog"]
			_reubicar_vehiculo_en_camino(veh, pf, i, nuevo_camino, nuevo_prog)


## Reciclaje inteligente tipo ATS/ETS2 cuando un vehículo queda bloqueado o termina una vía sin salida
func _reciclar_vehiculo_atascado(veh: VehiculoTraficoIA) -> void:
	if not is_instance_valid(veh):
		return
	# Guardia absoluta: JAMÁS desaparecer un vehículo dentro de despawn_radius (400m) ni en cámara
	var cam_r := get_viewport().get_camera_3d() if get_viewport() else null
	var pl_r := _find_player()
	var radio_sq := despawn_radius * despawn_radius
	if pl_r != null and is_instance_valid(pl_r) and pl_r.global_position.distance_squared_to(veh.global_position) <= radio_sq:
		return
	if cam_r != null and is_instance_valid(cam_r):
		if cam_r.global_position.distance_squared_to(veh.global_position) <= radio_sq:
			return
		if cam_r.is_position_in_frustum(veh.global_position + Vector3.UP):
			return

	var idx := _pool_vehiculos.find(veh)
	if idx == -1 or idx >= _pool_path_follows.size():
		return
	var pf: PathFollow3D = _pool_path_follows[idx]
	var camino_actual: Path3D = _pool_caminos_asignados[idx]
	if not is_instance_valid(pf) or all_paths.is_empty():
		return

	# Nunca reciclar ni desaparecer un vehículo que esté dentro de una rotonda o cruzándola
	if _vehiculo_en_rotonda(veh, pf):
		return

	var player := _find_player()
	var has_player := player != null and is_instance_valid(player)
	var player_pos := player.global_position if has_player else Vector3.ZERO

	var candidatos: Array[Path3D] = []
	for p in all_paths:
		if is_instance_valid(p) and p.curve != null and p.curve.get_baked_length() > 20.0 and not _es_rotonda(p) and not bool(p.get_meta("es_interseccion", false)):
			candidatos.append(p)
	if candidatos.is_empty():
		return

	var spawn_info := _buscar_punto_spawn_oculto(candidatos, player_pos, has_player, 145.0)
	if spawn_info.is_empty():
		return
	_reubicar_vehiculo_en_camino(veh, pf, idx, spawn_info["camino"], spawn_info["prog"])


func _reubicar_vehiculo_en_camino(veh: VehiculoTraficoIA, pf: PathFollow3D, idx: int, nuevo_camino: Path3D, nuevo_prog: float) -> void:
	if not is_instance_valid(nuevo_camino) or nuevo_camino.curve == null:
		return
	# Guardia absoluta del pool: prohibido sacar un vehículo de una rotonda o reubicarlo dentro de una
	if _es_rotonda(nuevo_camino) or _vehiculo_en_rotonda(veh, pf):
		return
	var pt_dest := nuevo_camino.to_global(nuevo_camino.curve.sample_baked(clampf(nuevo_prog, 0.0, nuevo_camino.curve.get_baked_length())))
	if _esta_en_zona_rotonda(pt_dest, 75.0):
		return
	if pf.get_parent() != nuevo_camino:
		pf.reparent(nuevo_camino, false)
	_pool_caminos_asignados[idx] = nuevo_camino
	pf.h_offset = 0.0
	pf.v_offset = 0.0
	pf.rotation = Vector3.ZERO
	pf.progress = nuevo_prog
	veh.sentido = 1
	veh._cruzando_interseccion = false
	veh._cruce_camino_destino = null
	veh._camino_siguiente_planificado = null
	veh._desfase_lateral_actual = 0.0
	veh._desfase_lateral_objetivo = 0.0
	veh.position = Vector3(0.0, veh.offset_y, 0.0)
	_alinear_vehiculo_a_camino(veh, nuevo_camino, nuevo_prog)
	veh.velocidad_actual = veh.velocidad_crucero * randf_range(0.85, 1.1)
	veh.distancia_lider = INF
	veh._distancia_ray_cache = INF
	veh.frenar_por_semaforo = false
	veh.luces_stop = false
	veh.visible = true
	veh.set_physics_process(true)
	veh._actualizar_contacto_suelo(1.0)


func _alinear_vehiculo_a_camino(veh: VehiculoTraficoIA, camino: Path3D, prog: float) -> void:
	if not is_instance_valid(veh) or not is_instance_valid(camino) or camino.curve == null:
		return
	var c_len := camino.curve.get_baked_length()
	if c_len <= 0.5:
		return
	var p0 := camino.to_global(camino.curve.sample_baked(clampf(prog, 0.0, c_len)))
	var prog1 := clampf(prog + 3.0 * float(veh.sentido), 0.0, c_len)
	if absf(prog1 - prog) < 0.2:
		prog1 = clampf(prog - 3.0 * float(veh.sentido), 0.0, c_len)
	var p1 := camino.to_global(camino.curve.sample_baked(prog1))
	var dir := (p1 - p0) if prog1 >= prog else (p0 - p1)
	if veh.sentido < 0:
		dir = -dir
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		veh.global_transform.basis = Basis.looking_at(dir.normalized(), Vector3.UP)


func _inicializar_salidas_rotonda() -> void:
	_salidas_calculadas = true
	_salidas_rotonda.clear()
	_entradas_rotonda.clear()
	_rotondas_cache.clear()
	for r in all_paths:
		if not _es_rotonda(r):
			continue
		_rotondas_cache.append(r)
		var r_len := r.curve.get_baked_length()
		var es_rot_editor := bool(r.get_meta("es_rotonda_editor", false))
		var min_len_brazo := 5.0 if es_rot_editor else 10.0
		var lista_salidas: Array = []
		var dist_sal_max := 26.0 if es_rot_editor else 14.0
		var dist_ent_max := 28.0 if es_rot_editor else 22.0
		for p in all_paths:
			if not is_instance_valid(p) or p == r or _es_rotonda(p) or p.curve == null or not p.is_inside_tree():
				continue
			var p_len := p.curve.get_baked_length()
			# Incluir brazos cortos de rotondas del editor (>= 5.0m)
			if p_len < min_len_brazo:
				continue
			var pt_ini := p.to_global(p.curve.sample_baked(0.0))
			var off_r := r.curve.get_closest_offset(r.to_local(pt_ini))
			var pt_r := r.to_global(r.curve.sample_baked(off_r))
			if pt_ini.distance_to(pt_r) <= dist_sal_max:
				var saltar_salida := (r.name == "Path3D2" and p.name == "Path3D5") or (r.name == "Path3D8" and p.name == "Path3D4")
				if not saltar_salida:
					var dir_p := p.to_global(p.curve.sample_baked(minf(3.0, p_len))) - pt_ini
					dir_p.y = 0.0
					var dir_r := r.to_global(r.curve.sample_baked(fposmod(off_r + 3.0, r_len))) - pt_r
					dir_r.y = 0.0
					var dir_ok := false
					if dir_p.length_squared() > 0.001 and dir_r.length_squared() > 0.001:
						var dn_p := dir_p.normalized()
						if dir_r.normalized().dot(dn_p) >= 0.30:
							dir_ok = true
						elif es_rot_editor:
							# Brazos radiales saliendo hacia afuera del anillo
							var out_vec := pt_ini - pt_r
							out_vec.y = 0.0
							if out_vec.length_squared() > 0.001 and out_vec.normalized().dot(dn_p) >= 0.35:
								dir_ok = true
					if dir_ok:
						var off_sal := minf(8.0, p_len * 0.5)
						var pt_sal := p.to_global(p.curve.sample_baked(off_sal))
						lista_salidas.append({"path": p, "offset": off_r, "offset_salida": off_sal, "pt_salida": pt_sal})

			# Registrar también entradas hacia la rotonda para Ceda el Paso anticipado
			if (p.name == "Path3D6" and r.name == "Path3D2") or (p.name == "TrafficLane3D2" and r.name == "Path3D8"):
				continue
			var pt_fin_p := p.to_global(p.curve.sample_baked(p_len))
			var off_ent_r := r.curve.get_closest_offset(r.to_local(pt_fin_p))
			var pt_ent_r := r.to_global(r.curve.sample_baked(off_ent_r))
			if pt_fin_p.distance_to(pt_ent_r) <= dist_ent_max:
				var dir_fin_p := pt_fin_p - p.to_global(p.curve.sample_baked(maxf(p_len - 3.0, 0.0)))
				dir_fin_p.y = 0.0
				var dir_ent_r := r.to_global(r.curve.sample_baked(fposmod(off_ent_r + 3.0, r_len))) - pt_ent_r
				dir_ent_r.y = 0.0
				var ent_ok := false
				if dir_fin_p.length_squared() > 0.001 and dir_ent_r.length_squared() > 0.001:
					var dn_fin := dir_fin_p.normalized()
					if dn_fin.dot(dir_ent_r.normalized()) >= 0.35:
						ent_ok = true
					elif es_rot_editor:
						var in_vec := pt_ent_r - pt_fin_p
						in_vec.y = 0.0
						if in_vec.length_squared() > 0.001 and dn_fin.dot(in_vec.normalized()) >= 0.35:
							ent_ok = true
				if ent_ok:
					var prev_ent: Dictionary = _entradas_rotonda.get(p, {})
					var d_ent := pt_fin_p.distance_to(pt_ent_r)
					if prev_ent.is_empty() or d_ent < float(prev_ent["dist"]):
						_entradas_rotonda[p] = {"rotonda": r, "pt_entrada": pt_ent_r, "dist": d_ent}
		if not lista_salidas.is_empty():
			_salidas_rotonda[r] = lista_salidas


func _es_rotonda(cam: Path3D) -> bool:
	if not is_instance_valid(cam) or cam.curve == null:
		return false
	if bool(cam.get_meta("es_rotonda_editor", false)):
		return true
	var c_len := cam.curve.get_baked_length()
	if c_len < 10.0 or c_len >= 400.0:
		return false
	var pt_ini := cam.to_global(cam.curve.sample_baked(0.0))
	var pt_end := cam.to_global(cam.curve.sample_baked(c_len))
	return pt_ini.distance_to(pt_end) < 15.0


func _esta_en_zona_rotonda(pt: Vector3, radio_exclusion: float = 75.0) -> bool:
	if not _salidas_calculadas:
		_inicializar_salidas_rotonda()
	var radio_sq := radio_exclusion * radio_exclusion
	for r in _rotondas_cache:
		if not is_instance_valid(r) or r.curve == null:
			continue
		var off := r.curve.get_closest_offset(r.to_local(pt))
		var pt_r := r.to_global(r.curve.sample_baked(off))
		if pt.distance_squared_to(pt_r) < radio_sq:
			return true
	return false


func _vehiculo_en_rotonda(veh: VehiculoTraficoIA, pf: PathFollow3D = null) -> bool:
	if is_instance_valid(pf):
		var cam_pf := pf.get_parent() as Path3D
		if _es_rotonda(cam_pf):
			return true
	if is_instance_valid(veh):
		if is_instance_valid(veh._cruce_camino_destino) and _es_rotonda(veh._cruce_camino_destino):
			return true
		if is_instance_valid(veh.path_follow):
			var cam_veh := veh.path_follow.get_parent() as Path3D
			if _es_rotonda(cam_veh):
				return true
		if _esta_en_zona_rotonda(veh.global_position, 45.0):
			return true
	return false


func _buscar_punto_spawn_oculto(caminos: Array[Path3D], player_pos: Vector3, has_player: bool, min_dist_player: float, permitir_en_vista: bool = false) -> Dictionary:
	var caminos_spawn: Array[Path3D] = []
	for c in caminos:
		if is_instance_valid(c) and not _es_rotonda(c) and not bool(c.get_meta("es_interseccion", false)):
			caminos_spawn.append(c)
	if caminos_spawn.is_empty():
		return {}

	# En mapas pequeños recién creados en el editor, ajustar distancia mínima al tamaño real de la red
	var max_dist_red: float = 0.0
	if has_player:
		for c in caminos_spawn:
			if is_instance_valid(c) and c.curve != null:
				var cl := c.curve.get_baked_length()
				max_dist_red = maxf(max_dist_red, player_pos.distance_to(c.to_global(c.curve.sample_baked(0.0))))
				max_dist_red = maxf(max_dist_red, player_pos.distance_to(c.to_global(c.curve.sample_baked(cl))))
	var min_dist_eff := min_dist_player
	if has_player and max_dist_red > 1.0 and max_dist_red < min_dist_player:
		min_dist_eff = clampf(max_dist_red * 0.60, 22.0, min_dist_player)

	# Priorizar puntos de entrada abiertos (Highways & Co. spawners) cuando existen
	var entradas_abiertas: Array[Path3D] = []
	for c in caminos_spawn:
		if _in_degree_caminos.has(c) and int(_in_degree_caminos[c]) == 0:
			entradas_abiertas.append(c)

	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var ref_cam_pos: Vector3 = cam.global_position if (cam != null and is_instance_valid(cam)) else player_pos
	var cam_fwd: Vector3 = (-cam.global_transform.basis.z) if (cam != null and is_instance_valid(cam)) else Vector3.ZERO
	cam_fwd.y = 0.0
	if cam_fwd.length_squared() > 0.001:
		cam_fwd = cam_fwd.normalized()
	var mundo := get_world_3d()
	var space: PhysicsDirectSpaceState3D = mundo.direct_space_state if mundo else null
	var mejor_camino: Path3D = null
	var mejor_prog: float = 0.0
	var mejor_score: float = -INF
	var hard_min_dist: float = clampf(min_dist_eff * 0.65, 35.0, 95.0) if has_player else 0.0

	for intento in range(64):
		var usar_entrada := (not entradas_abiertas.is_empty() and intento < 12)
		var cam_cand: Path3D = entradas_abiertas.pick_random() if usar_entrada else caminos_spawn.pick_random()
		if not is_instance_valid(cam_cand) or cam_cand.curve == null:
			continue
		var c_len := cam_cand.curve.get_baked_length()
		if c_len <= 10.0:
			continue
		var prog := randf_range(0.5, minf(8.0, c_len * 0.25)) if usar_entrada else randf_range(0.0, maxf(c_len - 10.0, 0.0))
		var pt := cam_cand.to_global(cam_cand.curve.sample_baked(prog))

		# Nunca generar coches dentro de la rotonda ni en sus entradas/salidas cercanas
		if _esta_en_zona_rotonda(pt, 75.0):
			continue

		# Preferir puntos con suelo/carretera real debajo (en carga inicial Terrain3D/vías aún pueden estar sincronizando colisión)
		var tiene_suelo := true
		if space != null:
			var q_suelo := PhysicsRayQueryParameters3D.create(pt + Vector3(0.0, 8.0, 0.0), pt - Vector3(0.0, 12.0, 0.0), 1)
			tiene_suelo = not space.intersect_ray(q_suelo).is_empty()
			if not tiene_suelo and not permitir_en_vista and intento < 36:
				continue

		var dist_p := pt.distance_to(player_pos) if has_player else min_dist_eff
		var dist_cam := pt.distance_to(ref_cam_pos) if (has_player and cam != null) else dist_p
		var dist_segura := minf(dist_p, dist_cam)
		if has_player and dist_p > despawn_radius * 0.95:
			continue
		# Bloqueo estricto: JAMÁS aparecer debajo o encima del jugador / cámara
		if has_player and dist_segura < hard_min_dist:
			continue

		# Bloqueo estricto durante reciclaje: no aparecer delante de la cámara (en carga inicial se permite si está lejos)
		if not permitir_en_vista and has_player and cam != null and is_instance_valid(cam) and dist_cam < 220.0:
			if cam.is_position_in_frustum(pt + Vector3.UP):
				continue
			if cam_fwd.length_squared() > 0.5:
				var to_pt := pt - ref_cam_pos
				to_pt.y = 0.0
				if to_pt.length_squared() > 1.0 and cam_fwd.dot(to_pt.normalized()) > 0.15:
					continue

		var cerca_otro := false
		for v in _pool_vehiculos:
			if is_instance_valid(v) and v.visible and v.global_position.distance_squared_to(pt) < 484.0: # < 22m
				cerca_otro = true
				break
		# Bloqueo estricto: JAMÁS spawnear o reciclar encima de otro vehículo IA
		if cerca_otro:
			continue

		if not has_player:
			return {"camino": cam_cand, "prog": prog}
		if has_player and dist_segura >= min_dist_eff:
			return {"camino": cam_cand, "prog": prog}

		var score := dist_segura + (25.0 if usar_entrada else 0.0)
		if score > mejor_score:
			mejor_score = score
			mejor_camino = cam_cand
			mejor_prog = prog

	if mejor_camino == null:
		return {}
	return {"camino": mejor_camino, "prog": mejor_prog}


func _espacio_libre_entrada_rotonda(camino_dest: Path3D, pt_destino: Vector3, radio: float, ignorar_veh: VehiculoTraficoIA) -> bool:
	for i in range(_pool_vehiculos.size()):
		var v := _pool_vehiculos[i] as VehiculoTraficoIA
		var pf := _pool_path_follows[i]
		if not is_instance_valid(v) or not is_instance_valid(pf) or not v.visible or v == ignorar_veh:
			continue
		var esta_en_dest := (pf.get_parent() == camino_dest and not v._cruzando_interseccion) or (v._cruce_camino_destino == camino_dest)
		if not esta_en_dest:
			continue
		var dist := v.global_position.distance_to(pt_destino)
		if dist < radio:
			# Si el vehículo ya superó el punto de entrada y se aleja hacia adelante (> 7 m), no bloquea la incorporación
			var fwd_v := -v.global_transform.basis.z
			fwd_v.y = 0.0
			var rel := v.global_position - pt_destino
			rel.y = 0.0
			if dist > 7.0 and rel.dot(fwd_v) > 0.0:
				continue
			return false
	return true


func _hay_vehiculo_cerca_en_camino(cam: Path3D, prog_objetivo: float, radio: float, ignorar_veh: VehiculoTraficoIA) -> bool:
	if not is_instance_valid(cam) or cam.curve == null:
		return false
	var c_len := cam.curve.get_baked_length()
	var es_cerrado := _es_rotonda(cam) or cam.curve.sample_baked(0.0).distance_to(cam.curve.sample_baked(c_len)) < 15.0
	for i in range(_pool_vehiculos.size()):
		var v := _pool_vehiculos[i] as VehiculoTraficoIA
		var pf := _pool_path_follows[i]
		if not is_instance_valid(v) or not is_instance_valid(pf) or not v.visible or v == ignorar_veh:
			continue
		if pf.get_parent() != cam:
			continue
		var diff := absf(pf.progress - prog_objetivo)
		if es_cerrado and c_len > 0.0:
			diff = minf(diff, c_len - diff)
		if diff < radio:
			return true
	return false


## Empalme y traspaso automático de vehículos entre nodos Path3D de la red vial
func traspasar_vehiculo_siguiente_camino(veh: VehiculoTraficoIA, camino_actual: Path3D, prog_nuevo: float, c_len: float) -> bool:
	var idx := _pool_vehiculos.find(veh)
	if idx == -1 or idx >= _pool_path_follows.size():
		return false
	var pf: PathFollow3D = _pool_path_follows[idx]
	if not is_instance_valid(pf):
		return false

	var saliendo_por_fin: bool = (veh.sentido >= 0)
	var dist_salida: float = c_len if saliendo_por_fin else 0.0
	var pt_fin := camino_actual.to_global(camino_actual.curve.sample_baked(dist_salida))
	var pt_antes := camino_actual.to_global(camino_actual.curve.sample_baked(clampf(dist_salida - 3.0 * float(veh.sentido), 0.0, c_len)))
	var dir_salida := (pt_fin - pt_antes)
	dir_salida.y = 0.0
	if dir_salida.length_squared() > 0.001:
		dir_salida = dir_salida.normalized()
	else:
		dir_salida = -veh.global_transform.basis.z
		dir_salida.y = 0.0
		dir_salida = dir_salida.normalized()

	var mejor_camino: Path3D = null
	var target_offset: float = 0.0
	var menor_score: float = INF

	# 0. Si ya está en una rotonda, continuar siempre dando la vuelta en SU MISMO anillo (evita saltos entre Path3D8 y Path3D2)
	if _es_rotonda(camino_actual):
		pf.progress = fposmod(prog_nuevo, maxf(c_len, 1.0))
		return true

	# 1. Si hay un carril ya pre-planificado (curvas/cruces continuos) o conexiones explícitas
	if is_instance_valid(veh._camino_siguiente_planificado) and veh._camino_siguiente_planificado != camino_actual and veh._camino_siguiente_planificado.curve != null:
		mejor_camino = veh._camino_siguiente_planificado
		target_offset = maxf(prog_nuevo - c_len, 0.0) if saliendo_por_fin else mejor_camino.curve.get_baked_length()

	var tl := camino_actual as TrafficLane3D
	if mejor_camino == null and tl != null and not tl.next_lanes.is_empty():
		var candidatos: Array[TrafficLane3D] = []
		for nxt in tl.next_lanes:
			if is_instance_valid(nxt) and nxt.is_active and nxt.curve != null:
				candidatos.append(nxt)
		if not candidatos.is_empty():
			mejor_camino = candidatos.pick_random()
			target_offset = maxf(prog_nuevo - c_len, 0.0) if saliendo_por_fin else mejor_camino.curve.get_baked_length()

	# 2. Empalme automático: inicios (0.0) de Path3D adelante, o puntos intermedios de bucles cerrados (rotondas)
	if mejor_camino == null:
		var right_salida := Vector3(-dir_salida.z, 0.0, dir_salida.x)
		for p in all_paths:
			if not is_instance_valid(p) or p == camino_actual or p.curve == null or not p.is_inside_tree():
				continue
			var p_len := p.curve.get_baked_length()
			# Incluir conectores cortos de intersección (>= 3.0m) para no perder el empalme en cruces
			if p_len < 3.0:
				continue

			var pt_ini := p.to_global(p.curve.sample_baked(0.0))
			var pt_end := p.to_global(p.curve.sample_baked(p_len))
			var es_bucle_cerrado := pt_ini.distance_to(pt_end) < 15.0

			if es_bucle_cerrado:
				# Emparejar carril interior (Path3D6) con rotonda pequeña (Path3D8) y exterior con grande (Path3D2)
				if camino_actual.name == "Path3D6" and p.name == "Path3D2":
					continue
				if camino_actual.name == "TrafficLane3D2" and p.name == "Path3D8":
					continue
				# Incorporación a rotondas o anillos cerrados en el punto más cercano de la circunferencia
				var off_cercano := p.curve.get_closest_offset(p.to_local(pt_fin))
				var pt_cercano := p.to_global(p.curve.sample_baked(off_cercano))
				var to_cercano := pt_cercano - pt_fin
				to_cercano.y = 0.0
				var d_cercano := to_cercano.length()
				var d_max_inc := 28.0 if bool(p.get_meta("es_rotonda_editor", false)) else 22.0
				if d_cercano <= d_max_inc:
					if d_cercano <= 1.5 or dir_salida.dot(to_cercano / d_cercano) >= 0.0:
						var pt_fwd_ring := p.to_global(p.curve.sample_baked(fposmod(off_cercano + 3.0, p_len)))
						var dir_ring := pt_fwd_ring - pt_cercano
						dir_ring.y = 0.0
						var es_rot_ed := bool(p.get_meta("es_rotonda_editor", false))
						var alineado_ring := dir_ring.length_squared() > 0.001 and dir_salida.dot(dir_ring.normalized()) >= (0.0 if es_rot_ed else 0.35)
						if alineado_ring:
							var desvio_ring := absf(right_salida.dot(to_cercano))
							if desvio_ring <= (16.0 if es_rot_ed else 12.0):
								var score_ring := d_cercano + desvio_ring * 2.0
								if score_ring < menor_score:
									menor_score = score_ring
									mejor_camino = p
									target_offset = fposmod(off_cercano + 4.0, p_len)
				continue

			var to_ini := pt_ini - pt_fin
			to_ini.y = 0.0
			var d_ini := to_ini.length()
			if d_ini > 45.0:
				continue

			# Permitir giros a izquierda/derecha en empalmes cercanos (<= 6.5m); exigir cono frontal si está más lejos
			var es_empalme_directo := (d_ini <= 6.5)
			if d_ini > 0.5:
				var dir_al_ini := to_ini / d_ini
				var min_dot_cono := -0.10 if es_empalme_directo else 0.45
				if dir_salida.dot(dir_al_ini) < min_dot_cono:
					continue

			# La vía de adelante debe ir hacia adelante o girar a 90° en un empalme directo
			var pt_fwd := p.to_global(p.curve.sample_baked(minf(3.0, p_len)))
			var dir_p := pt_fwd - pt_ini
			dir_p.y = 0.0
			if dir_p.length_squared() > 0.001:
				var min_dot_dir := -0.15 if es_empalme_directo else 0.35
				if dir_salida.dot(dir_p.normalized()) < min_dot_dir:
					continue

			# Penalizar desvío lateral para preferir el carril alineado cuando hay varias opciones
			var desvio_lat := absf(right_salida.dot(to_ini))
			var score := d_ini + desvio_lat * (2.0 if es_empalme_directo else 4.0)
			if score < menor_score:
				menor_score = score
				mejor_camino = p
				target_offset = 0.0

	# 2.5 Respaldo amplio en intersecciones: si no hubo coincidencia estricta, buscar cualquier carril cercano (<= 22m)
	# que no sea en sentido contrario exacto, para que los vehículos NUNCA se congelen ni desaparezcan en un cruce
	if mejor_camino == null:
		var mejor_d_respaldo := 22.0
		for p in all_paths:
			if not is_instance_valid(p) or p == camino_actual or p.curve == null or not p.is_inside_tree():
				continue
			var p_len := p.curve.get_baked_length()
			if p_len < 3.0:
				continue
			var pt_ini := p.to_global(p.curve.sample_baked(0.0))
			var d_ini := pt_fin.distance_to(pt_ini)
			if d_ini < mejor_d_respaldo:
				var pt_fwd := p.to_global(p.curve.sample_baked(minf(3.0, p_len)))
				var dir_p := pt_fwd - pt_ini
				dir_p.y = 0.0
				if dir_p.length_squared() > 0.001 and dir_salida.dot(dir_p.normalized()) >= -0.55:
					mejor_d_respaldo = d_ini
					mejor_camino = p
					target_offset = 0.0

	if mejor_camino != null and mejor_camino.curve != null:
		var clamped_off := clampf(target_offset, 0.0, mejor_camino.curve.get_baked_length())
		var pt_destino := mejor_camino.to_global(mejor_camino.curve.sample_baked(clamped_off))
		var radio_libre := 7.0 if _es_rotonda(mejor_camino) else maxf(veh.longitud_vehiculo * 0.8 + 2.0, 7.5)
		if not _punto_destino_libre_de_vehiculos(pt_destino, radio_libre, veh):
			# Esperar al borde del empalme sin invadir, fusionarse ni desaparecer
			pf.progress = c_len if saliendo_por_fin else 0.0
			veh.velocidad_actual = 0.0
			veh.luces_stop = true
			return true
		if pt_fin.distance_to(pt_destino) > 3.5 and veh.has_method("iniciar_cruce_interseccion"):
			veh.iniciar_cruce_interseccion(mejor_camino, clamped_off, pt_destino)
			return true
		finalizar_cruce_camino(veh, mejor_camino, clamped_off)
		return true

	# 3. Fin de vía sin continuación: JAMÁS desaparecer dentro del anillo persistente (despawn_radius = 400m) ni en cámara
	var cam_vista := get_viewport().get_camera_3d() if get_viewport() else null
	var dist_cam_v := cam_vista.global_position.distance_to(veh.global_position) if (cam_vista != null and is_instance_valid(cam_vista)) else veh.distancia_al_jugador
	var en_vista := (cam_vista != null and is_instance_valid(cam_vista) and cam_vista.is_position_in_frustum(veh.global_position + Vector3.UP))
	if en_vista or veh.distancia_al_jugador <= despawn_radius or dist_cam_v <= despawn_radius:
		pf.progress = c_len if saliendo_por_fin else 0.0
		veh.velocidad_actual = 0.0
		veh.luces_stop = true
		return true

	_reciclar_vehiculo_atascado(veh)
	return true


## Verifica que no haya otro vehículo IA ocupando el punto de entrada/empalme (evita fusiones en cruces)
func _punto_destino_libre_de_vehiculos(pt_destino: Vector3, radio: float, ignorar_veh: VehiculoTraficoIA) -> bool:
	var radio_sq := radio * radio
	for v in _pool_vehiculos:
		if not is_instance_valid(v) or not v.visible or v == ignorar_veh:
			continue
		if v.global_position.distance_squared_to(pt_destino) < radio_sq:
			return false
	return true


func finalizar_cruce_camino(veh: VehiculoTraficoIA, mejor_camino: Path3D, target_offset: float) -> void:
	var idx := _pool_vehiculos.find(veh)
	if idx == -1 or idx >= _pool_path_follows.size():
		return
	var pf: PathFollow3D = _pool_path_follows[idx]
	if not is_instance_valid(pf) or not is_instance_valid(mejor_camino) or mejor_camino.curve == null:
		return
	var basis_prev := veh.global_transform.basis
	pf.reparent(mejor_camino, false)
	_pool_caminos_asignados[idx] = mejor_camino
	pf.h_offset = 0.0
	pf.v_offset = 0.0
	pf.rotation = Vector3.ZERO
	pf.progress = clampf(target_offset, 0.0, mejor_camino.curve.get_baked_length())
	veh.sentido = 1
	veh.position = Vector3(0.0, veh.offset_y, 0.0)
	veh.global_transform.basis = basis_prev
	veh._camino_siguiente_planificado = null
	veh._desfase_lateral_actual = 0.0
	veh._desfase_lateral_objetivo = 0.0
	veh._actualizar_contacto_suelo(1.0)


func _find_player() -> Node3D:
	if is_instance_valid(_cached_player) and _cached_player.is_inside_tree():
		return _cached_player

	# 1. Buscar vehículo activo conducido por el jugador
	if is_inside_tree():
		for v in get_tree().get_nodes_in_group("Vehiculo"):
			if v is Node3D and is_instance_valid(v) and v.get("activo") == true:
				_cached_player = v
				return _cached_player

	# 2. Buscar personaje a pie
	if is_inside_tree():
		for g in ["jugador", "player"]:
			var p = get_tree().get_first_node_in_group(g) as Node3D
			if p and is_instance_valid(p):
				_cached_player = p
				return _cached_player

	# 3. Fallback a la cámara 3D activa
	var cam = get_viewport().get_camera_3d() if get_viewport() else null
	if cam and is_instance_valid(cam):
		var par = cam.get_parent() as Node3D
		if par:
			return par

	return null


# ══════════════════════════════════════════════════════════════════════════════
#  MÉTODOS PÚBLICOS DE COMPATIBILIDAD (GPS Y SPAWN MANUAL)
# ══════════════════════════════════════════════════════════════════════════════

func find_route_lanes(start_pos: Vector3, target_pos: Vector3) -> Array[TrafficLane3D]:
	if not _graph_built:
		build_network_graph()

	var result: Array[TrafficLane3D] = []
	var start_lane = get_nearest_lane(start_pos)
	var target_lane = get_nearest_lane(target_pos)

	if not start_lane or not target_lane or not _lane_to_id.has(start_lane) or not _lane_to_id.has(target_lane):
		return result

	var start_id = _lane_to_id[start_lane]
	var target_id = _lane_to_id[target_lane]

	var id_path = _astar.get_id_path(start_id, target_id)
	for id in id_path:
		if _id_to_lane.has(id):
			result.append(_id_to_lane[id])

	return result


func find_route_points(start_pos: Vector3, target_pos: Vector3) -> PackedVector3Array:
	var route_lanes = find_route_lanes(start_pos, target_pos)
	var points = PackedVector3Array()

	if route_lanes.is_empty():
		return points

	points.append(start_pos)
	var total_lanes := route_lanes.size()
	for i in range(total_lanes):
		var lane: TrafficLane3D = route_lanes[i]
		if not lane or not lane.curve:
			continue
		var c := lane.curve
		var clen := c.get_baked_length()
		if clen <= 0.1:
			continue
		var off_ini := 0.0
		var off_fin := clen
		if i == 0:
			off_ini = clampf(c.get_closest_offset(lane.to_local(start_pos)), 0.0, clen)
		if i == total_lanes - 1:
			off_fin = clampf(c.get_closest_offset(lane.to_local(target_pos)), 0.0, clen)

		# Recorrer la curva en el sentido correcto entre off_ini y off_fin
		var step := 4.0
		if off_ini <= off_fin:
			var d := off_ini
			while d < off_fin:
				points.append(lane.to_global(c.sample_baked(d)))
				d += step
			points.append(lane.to_global(c.sample_baked(off_fin)))
		else:
			var d := off_ini
			while d > off_fin:
				points.append(lane.to_global(c.sample_baked(d)))
				d -= step
			points.append(lane.to_global(c.sample_baked(off_fin)))
	points.append(target_pos)
	return points


func get_nearest_lane(pos: Vector3) -> TrafficLane3D:
	var best_lane: TrafficLane3D = null
	var best_dist = INF

	for lane in lanes:
		if not lane or not lane.is_active:
			continue
		var dist := INF
		if lane.curve != null and lane.curve.get_baked_length() > 0.1:
			var local_pos := lane.to_local(pos)
			var closest_pt := lane.curve.get_closest_point(local_pos)
			var world_pt := lane.to_global(closest_pt)
			dist = pos.distance_squared_to(world_pt)
		else:
			var l_len = lane.get_total_length()
			var mid = lane.sample_point_at_distance(l_len * 0.5)
			dist = pos.distance_squared_to(mid)
		if dist < best_dist:
			best_dist = dist
			best_lane = lane

	return best_lane


func spawn_vehicle(vehicle_scene: PackedScene = null, spawn_lane: TrafficLane3D = null) -> Node:
	if not trafico_habilitado:
		return null
	var escenas := _obtener_escenas_validas()
	if escenas.is_empty() and vehicle_scene == null:
		return null

	var scene_to_use = vehicle_scene if vehicle_scene else escenas.pick_random()
	var instance = scene_to_use.instantiate()

	var target_path: Path3D = spawn_lane
	if target_path != null and _es_rotonda(target_path):
		instance.queue_free()
		return null
	if target_path == null and not all_paths.is_empty():
		var validos_spawn: Array[Path3D] = []
		for p in all_paths:
			if is_instance_valid(p) and p.curve != null and not _es_rotonda(p) and not bool(p.get_meta("es_interseccion", false)):
				validos_spawn.append(p)
		if validos_spawn.is_empty():
			instance.queue_free()
			return null
		target_path = validos_spawn.pick_random()

	if target_path != null:
		var pf := PathFollow3D.new()
		pf.loop = true
		pf.rotation_mode = PathFollow3D.ROTATION_NONE
		target_path.add_child(pf)
		var c_len := target_path.curve.get_baked_length()
		var prog := randf_range(0.0, c_len)
		if _esta_en_zona_rotonda(target_path.to_global(target_path.curve.sample_baked(prog)), 75.0):
			pf.queue_free()
			instance.queue_free()
			return null
		pf.progress = prog
		pf.add_child(instance)

		if instance is VehiculoTraficoIA:
			var veh = instance as VehiculoTraficoIA
			veh.position = Vector3(0.0, veh.offset_y, 0.0)
			veh.rotation = Vector3.ZERO
			veh.path_follow = pf
			veh.visible = true
			veh.set_physics_process(true)
			veh._actualizar_contacto_suelo(1.0)
	else:
		add_child(instance)

	return instance
