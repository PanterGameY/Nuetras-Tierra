class_name RedTraficoEditor
extends RefCounted

## RedTraficoEditor.gd — Generador de red vial direccional estilo Highways & Co.
## Construye carriles curvos de alta precisión sobre curvas RoadSegment, arcos Bezier en
## intersecciones RoadIntersection, anillos circulares en rotondas IslaRotonda y
## fases de control (semáforo / PARE / ceda el paso) para ModoPrueba.

const TrafficLane3DSc := preload("res://sistema_trafico_gps/TrafficLane3D.gd")
const RoadSegmentSc := preload("res://addons/road-generator/nodes/road_segment.gd")
const IntersectionNGonSc := preload("res://addons/road-generator/procgen/intersection_ngon.gd")

const STOP_ROW_SIZE := 3.2

enum TipoVia {
	CALLE_1_CARRIL = 0,
	CALLE_2_VIAS = 1,
	CARRETERA_NACIONAL = 2,
	AVENIDA_4_VIAS = 3,
	AUTOPISTA_6_VIAS = 4,
	DOBLE_CALZADA_8C = 5,
	TROCHA = 6,
	VIA_ADOQUINADA = 7,
	VIA_RECEBO = 8,
	CICLOVIA_PEATONAL = 9,
	CALLE_3_VIAS = 10,
}

## Construye toda la red de carriles dentro de `traffic_mgr` a partir de `road_container`.
## Retorna un resumen con estadísticas útiles (número de carriles, metros totales, etc.).
static func construir_red_trafico(road_container: RoadContainer, traffic_mgr: TrafficNetworkManager3D) -> Dictionary:
	var stats := {
		"carriles_via": 0,
		"carriles_cruce": 0,
		"carriles_rotonda": 0,
		"metros_totales": 0.0,
		"vehiculos_sugeridos": 6,
	}
	if not is_instance_valid(road_container) or not is_instance_valid(traffic_mgr):
		return stats

	var seg_lanes: Array[TrafficLane3D] = []
	var inter_lanes: Array[TrafficLane3D] = []
	var rotonda_lanes: Array[TrafficLane3D] = []
	var metros_totales: float = 0.0

	# 1. Carriles direccionales de alta densidad en cada RoadSegment (curvas, rectas, puentes, rampas)
	for seg_obj in road_container.get_segments():
		var seg := seg_obj as RoadSegmentSc
		if not is_instance_valid(seg) or not seg.curve or seg.curve.get_baked_length() < 0.8:
			continue
		if not is_instance_valid(seg.start_point) or not is_instance_valid(seg.end_point):
			continue
		if _es_ciclovia_o_no_vehicular(seg.start_point, seg.end_point):
			continue

		var creados := _construir_carriles_segmento(seg, traffic_mgr)
		for lane in creados:
			seg_lanes.append(lane)
			metros_totales += lane.get_total_length()
			stats["carriles_via"] += 1

	# 2. Carriles curvos Bezier dentro de cada RoadIntersection + control de tráfico
	var lista_intersecciones: Array[Dictionary] = []
	for inter_obj in road_container.get_intersections():
		var inter := inter_obj as RoadIntersection
		if not is_instance_valid(inter) or inter.edge_points.size() < 2:
			continue
		var res_inter := _construir_carriles_interseccion(inter, traffic_mgr)
		var l_cruce: Array[TrafficLane3D] = res_inter["lanes"]
		for lane in l_cruce:
			inter_lanes.append(lane)
			metros_totales += lane.get_total_length()
			stats["carriles_cruce"] += 1
		if not l_cruce.is_empty():
			lista_intersecciones.append(res_inter["info"])

	# 2b. Carriles internos y prioridades para cruces procedurales (CruceProcedural_*)
	for cp_node in _obtener_nodos_cruce_procedural(road_container):
		var res_cp := _construir_carriles_cruce_procedural(cp_node, traffic_mgr)
		var l_cp: Array[TrafficLane3D] = res_cp["lanes"]
		for ln in l_cp:
			inter_lanes.append(ln)
			metros_totales += ln.get_total_length()
			stats["carriles_cruce"] += 1
		if not l_cp.is_empty():
			lista_intersecciones.append(res_cp["info"])

	# 3. Anillos circulares antihorarios multicarril para rotondas del editor (IslaRotonda_*)
	for rot_node in _obtener_nodos_rotonda(road_container):
		var rot_lista := _construir_carriles_rotonda(rot_node, traffic_mgr)
		for rot_lane in rot_lista:
			rotonda_lanes.append(rot_lane)
			metros_totales += rot_lane.get_total_length()
			stats["carriles_rotonda"] += 1

	# 4. Conectar topología direccional continua (tramo->tramo, tramo->cruce->tramo, tramo<->rotonda)
	_conectar_red_direccional(seg_lanes, inter_lanes, rotonda_lanes)

	# 5. Registrar controladores de semáforos / PARE / ceda el paso en el manager
	if traffic_mgr.has_method("configurar_intersecciones_editor"):
		traffic_mgr.configurar_intersecciones_editor(lista_intersecciones)

	stats["metros_totales"] = metros_totales
	# Densidad adaptativa: cómoda incluso en 1 carretera de prueba, densa en ciudades grandes
	stats["vehiculos_sugeridos"] = clampi(int(roundf(metros_totales / 75.0)), 4, 24)
	traffic_mgr.max_ai_vehicles = stats["vehiculos_sugeridos"]

	traffic_mgr.build_network_graph()
	return stats


static func _es_ciclovia_o_no_vehicular(sp: RoadPoint, ep: RoadPoint) -> bool:
	var tv_s := int(sp.get_meta("tipo_via", -1))
	var tv_e := int(ep.get_meta("tipo_via", -1))
	return tv_s == int(TipoVia.CICLOVIA_PEATONAL) or tv_e == int(TipoVia.CICLOVIA_PEATONAL)


static func _velocidad_por_tipo_via(sp: RoadPoint, ep: RoadPoint) -> float:
	var tv := int(sp.get_meta("tipo_via", int(ep.get_meta("tipo_via", TipoVia.CALLE_2_VIAS))))
	match tv:
		TipoVia.TROCHA:
			return 32.0
		TipoVia.VIA_ADOQUINADA, TipoVia.VIA_RECEBO:
			return 40.0
		TipoVia.CALLE_1_CARRIL, TipoVia.CALLE_2_VIAS:
			return 52.0
		TipoVia.CALLE_3_VIAS:
			return 60.0
		TipoVia.CARRETERA_NACIONAL, TipoVia.AVENIDA_4_VIAS:
			return 72.0
		TipoVia.AUTOPISTA_6_VIAS, TipoVia.DOBLE_CALZADA_8C:
			return 90.0
		_:
			return 55.0


static func _construir_carriles_segmento(seg: RoadSegmentSc, traffic_mgr: TrafficNetworkManager3D) -> Array[TrafficLane3D]:
	var resultado: Array[TrafficLane3D] = []
	var sp := seg.start_point
	var ep := seg.end_point
	var matched: Array = seg._match_lanes()
	if matched.is_empty():
		return resultado

	var start_lane_off: float = float(sp.get_rev_lane_count()) if sp.alignment == RoadPoint.Alignment.DIVIDER else float(sp.traffic_dir.size()) * 0.5
	var end_lane_off: float = float(ep.get_rev_lane_count()) if ep.alignment == RoadPoint.Alignment.DIVIDER else float(ep.traffic_dir.size()) * 0.5
	var start_offset: float = (start_lane_off - 0.5) * sp.lane_width
	var end_offset: float = (end_lane_off - 0.5) * ep.lane_width

	var lane_shift := {"reverse": 0, "forward": 0}
	var lanes_added: int = 0
	var vel_via := _velocidad_por_tipo_via(sp, ep)
	var c_seg := seg.curve
	var seg_len := c_seg.get_baked_length()
	var num_muestras := clampi(int(ceilf(seg_len / 3.0)) + 1, 3, 56)

	for m in matched:
		var ln_type: int = int(m[0])
		var ln_dir: int = int(m[1])
		var prior_tag: String = str(m[2])
		var next_tag: String = str(m[3])

		var tmp := seg.get_transition_offset(ln_type, ln_dir, lane_shift)
		var in_off: float = float(lanes_added) * sp.lane_width - start_offset + float(tmp[0])
		var out_off: float = float(lanes_added) * ep.lane_width - end_offset + float(tmp[1])
		lanes_added += 1

		# En curvas muy cerradas usamos muestreo denso ortogonal al centroline (sin deriva Bezier)
		var puntos_mundo := PackedVector3Array()
		for k in range(num_muestras):
			var u := float(k) / float(num_muestras - 1)
			var dist := u * seg_len
			var pt_loc := c_seg.sample_baked(dist)
			var pt_p0 := c_seg.sample_baked(maxf(dist - 0.8, 0.0))
			var pt_p1 := c_seg.sample_baked(minf(dist + 0.8, seg_len))
			var tangent := (pt_p1 - pt_p0)
			if tangent.length_squared() < 0.0001:
				tangent = Vector3.BACK
			else:
				tangent = tangent.normalized()

			var xform_loc := c_seg.sample_baked_with_rotation(dist)
			var up_vec := xform_loc.basis.y.normalized()
			if up_vec.length_squared() < 0.01:
				up_vec = Vector3.UP
			var side_vec := up_vec.cross(tangent).normalized()
			if side_vec.length_squared() < 0.01:
				side_vec = Vector3.RIGHT

			var t_suave := smoothstep(0.0, 1.0, u)
			var off_lat := lerpf(in_off, out_off, t_suave)
			var pt_world := seg.to_global(pt_loc + side_vec * off_lat)
			puntos_mundo.append(pt_world)

		# LaneDir.REVERSE va start -> end (+off negativos / lado derecho mirando a end);
		# LaneDir.FORWARD va end -> start (+off positivos / lado derecho mirando a start).
		var invertir := (ln_dir == RoadPoint.LaneDir.FORWARD)
		var curva_lane := _crear_curva_suave_desde_puntos(puntos_mundo, invertir)
		if curva_lane.get_baked_length() < 0.5:
			continue

		var lane := TrafficLane3DSc.new()
		lane.name = "Lane_%s_p%s_n%s_%d" % [seg.name, prior_tag, next_tag, lanes_added]
		lane.curve = curva_lane
		lane.speed_limit = vel_via
		lane.lane_width = lerpf(sp.lane_width, ep.lane_width, 0.5)
		lane.lane_type = TrafficLane3DSc.LaneType.SALIDA if ln_type == RoadPoint.LaneType.TRANSITION_REM else (TrafficLane3DSc.LaneType.ACELERACION if ln_type == RoadPoint.LaneType.TRANSITION_ADD else TrafficLane3DSc.LaneType.NORMAL)
		lane.set_meta("prior_tag", prior_tag)
		lane.set_meta("next_tag", next_tag)
		lane.set_meta("lane_dir", ln_dir)
		lane.set_meta("es_via_editor", true)
		traffic_mgr.add_child(lane)
		traffic_mgr.lanes.append(lane)
		traffic_mgr.all_paths.append(lane)
		resultado.append(lane)

	return resultado


static func obtener_prioridad_brazo(inter: RoadIntersection, edge: RoadPoint) -> String:
	if not is_instance_valid(inter):
		return "semaforo"
	var mapa = inter.get_meta("prioridad_ramales", {})
	if mapa is Dictionary and is_instance_valid(edge) and mapa.has(edge.name):
		var p := str(mapa[edge.name])
		if p == "libre":
			return "prioridad"
		return p
	var gen := str(inter.get_meta("control_trafico", "semaforo"))
	return "prioridad" if gen == "libre" else gen


static func calcular_puntos_arco_cruce(
		entry: Vector3, entry_dir: Vector3,
		exit_pt: Vector3, exit_dir: Vector3,
		w_in: float, w_out: float,
		extend_exit: bool) -> PackedVector3Array:
	var dir_in := entry_dir.normalized()
	var dir_out := exit_dir.normalized()
	var stop_in := STOP_ROW_SIZE * (w_in / RoadPoint.DEFAULT_LANE_WIDTH)
	var stop_out := STOP_ROW_SIZE * (w_out / RoadPoint.DEFAULT_LANE_WIDTH)
	var p_start := entry - dir_in * stop_in
	var p_end := (exit_pt + dir_out * stop_out) if extend_exit else exit_pt
	var es_retorno_u := dir_in.dot(dir_out) < -0.75
	var handle := clampf(entry.distance_to(exit_pt) * 1.15, 7.5, 16.0) if es_retorno_u else clampf(entry.distance_to(exit_pt) * 0.42, 2.5, 22.0)

	var curva_tmp := Curve3D.new()
	curva_tmp.add_point(p_start, Vector3.ZERO, dir_in * (stop_in * 0.35))
	curva_tmp.add_point(entry, -dir_in * (stop_in * 0.35), dir_in * handle)
	if extend_exit:
		curva_tmp.add_point(exit_pt, -dir_out * handle, dir_out * (stop_out * 0.35))
		curva_tmp.add_point(p_end, -dir_out * (stop_out * 0.35), Vector3.ZERO)
	else:
		curva_tmp.add_point(exit_pt, -dir_out * handle, Vector3.ZERO)

	var total_l := curva_tmp.get_baked_length()
	var pts := PackedVector3Array()
	if total_l < 1.0:
		return pts
	var steps := clampi(int(ceilf(total_l / 2.2)) + 1, 5, 28)
	for s in range(steps):
		pts.append(curva_tmp.sample_baked((float(s) / float(steps - 1)) * total_l))
	return pts


## Calcula los nodos de carril (entradas, salidas) y conexiones efectivas de una intersección.
## Compartido entre la simulación de tráfico y la visualización/edición 3D de Conectores de Carril.
static func calcular_topologia_interseccion(inter: RoadIntersection) -> Dictionary:
	var entradas: Array[Dictionary] = []
	var salidas: Dictionary = {}
	var salidas_lista: Array[Dictionary] = []
	var conexiones: Dictionary = {}
	if not is_instance_valid(inter) or inter.edge_points.is_empty():
		return {"entradas": entradas, "salidas": salidas, "salidas_lista": salidas_lista, "conexiones": conexiones}

	var edges: Array[RoadPoint] = inter.edge_points
	var primaries := _computar_primarios_interseccion(edges, inter)
	var salir_por_brazo: Array = []
	salir_por_brazo.resize(edges.size())

	# 1. Recolectar carriles salientes de cada brazo
	for j in range(edges.size()):
		var edge_out := edges[j]
		if not is_instance_valid(edge_out) or _es_ciclovia_o_no_vehicular(edge_out, edge_out):
			salir_por_brazo[j] = []
			continue
		var facing_out := _obtener_facing_borde(edge_out, inter)
		if facing_out == -1:
			salir_por_brazo[j] = []
			continue
		var dir_salida := RoadPoint.LaneDir.FORWARD if facing_out == 1 else RoadPoint.LaneDir.REVERSE
		var exiting := _carriles_direccionales(edge_out, dir_salida)
		var out_dir_vec := -_dir_hacia_cruce(edge_out, inter)
		var lista_b: Array[Dictionary] = []
		for dst in exiting:
			var d_tag := str(dst["tag"])
			var dst_key := "%s:%s" % [edge_out.name, d_tag]
			var info_out := {
				"key": dst_key,
				"edge": edge_out,
				"edge_idx": j,
				"lane_idx": int(dst["index"]),
				"tag": d_tag,
				"pos": _pos_parada_carril(edge_out, inter, int(dst["index"])),
				"dir": out_dir_vec,
				"lane_width": edge_out.lane_width,
				"extend_exit": true,
			}
			salidas[dst_key] = info_out
			salidas_lista.append(info_out)
			lista_b.append(info_out)
		salir_por_brazo[j] = lista_b

	var con_meta = inter.get_meta("conexiones_carriles", {})
	var mapa_custom: Dictionary = con_meta if (con_meta is Dictionary) else {}

	# 2. Recolectar carriles entrantes y sus destinos por defecto / personalizados
	for i in range(edges.size()):
		var edge := edges[i]
		if not is_instance_valid(edge) or _es_ciclovia_o_no_vehicular(edge, edge):
			continue
		var facing := _obtener_facing_borde(edge, inter)
		if facing == -1:
			continue
		var dir_entrada := RoadPoint.LaneDir.REVERSE if facing == 1 else RoadPoint.LaneDir.FORWARD
		var entering := _carriles_direccionales(edge, dir_entrada)
		if entering.is_empty():
			continue

		var entry_dir := _dir_hacia_cruce(edge, inter)
		var arm_key := Vector2(entry_dir.x, entry_dir.z).normalized()
		var primary: int = primaries[i]
		var prio_brazo := obtener_prioridad_brazo(inter, edge)

		for k in range(entering.size()):
			var src: Dictionary = entering[k]
			var s_tag := str(src["tag"])
			var src_key := "%s:%s" % [edge.name, s_tag]
			var defaults: Array[String] = []
			var stay_targets: Array[String] = []

			# Recto principal
			if primary >= 0:
				var ex_prim: Array = salir_por_brazo[primary]
				if not ex_prim.is_empty():
					var tgt_p: Dictionary = ex_prim[mini(k, ex_prim.size() - 1)]
					var dk_p := str(tgt_p["key"])
					defaults.append(dk_p)
					stay_targets.append(dk_p)

			# Giros derecha / izquierda por defecto
			for j in range(edges.size()):
				if j == i or j == primary or not is_instance_valid(edges[j]):
					continue
				var ex_j: Array = salir_por_brazo[j]
				if ex_j.is_empty():
					continue
				var ref_edge := edges[primary] if primary >= 0 else null
				var giro_der := _es_giro_derecha(edge, edges[j], ref_edge, inter)
				var perm_src := (k == entering.size() - 1) if giro_der else (k == 0)
				if not perm_src:
					continue
				var tgt_t: Dictionary = ex_j[ex_j.size() - 1] if giro_der else ex_j[0]
				var dk_t := str(tgt_t["key"])
				if not defaults.has(dk_t):
					defaults.append(dk_t)

			var targets_efectivos: Array[String] = []
			if mapa_custom.has(src_key):
				var arr_raw = mapa_custom[src_key]
				if arr_raw is Array:
					for item in arr_raw:
						var dk := str(item)
						if salidas.has(dk) and not targets_efectivos.has(dk):
							targets_efectivos.append(dk)
			else:
				targets_efectivos = defaults.duplicate()

			var uturn_key := ""
			var ex_mismo: Array = salir_por_brazo[i]
			if k == 0 and not ex_mismo.is_empty():
				uturn_key = str((ex_mismo[0] as Dictionary)["key"])

			entradas.append({
				"key": src_key,
				"edge": edge,
				"edge_idx": i,
				"lane_idx": int(src["index"]),
				"tag": s_tag,
				"pos": _pos_parada_carril(edge, inter, int(src["index"])),
				"dir": entry_dir,
				"lane_width": edge.lane_width,
				"arm_key": arm_key,
				"prioridad": prio_brazo,
				"default_targets": defaults,
				"stay_targets": stay_targets,
				"uturn_target": uturn_key,
			})
			conexiones[src_key] = targets_efectivos

	return {
		"entradas": entradas,
		"salidas": salidas,
		"salidas_lista": salidas_lista,
		"conexiones": conexiones,
	}


static func _construir_carriles_interseccion(inter: RoadIntersection, traffic_mgr: TrafficNetworkManager3D) -> Dictionary:
	var resultado: Array[TrafficLane3D] = []
	var inter_id := inter.get_instance_id()
	var modo_ctrl := str(inter.get_meta("control_trafico", "semaforo"))
	var info := {
		"id": inter_id,
		"centro": inter.global_position,
		"modo": modo_ctrl,
		"arms": [], # [{dir: Vector2, prioridad: String, lanes: Array[TrafficLane3D]}]
		"lanes": resultado,
	}

	var topo := calcular_topologia_interseccion(inter)
	var entradas: Array = topo["entradas"]
	var salidas: Dictionary = topo["salidas"]
	var conexiones: Dictionary = topo["conexiones"]
	var arms_dict: Dictionary = {}
	var arms_prio: Dictionary = {}

	for ent_raw in entradas:
		var ent: Dictionary = ent_raw
		var src_key := str(ent["key"])
		var targets: Array = conexiones.get(src_key, [])
		var arm_key: Vector2 = ent["arm_key"]
		var prio_brazo := str(ent["prioridad"])
		var pt_entry: Vector3 = ent["pos"]
		var entry_dir: Vector3 = ent["dir"]
		var w_in: float = float(ent["lane_width"])

		if not targets.is_empty():
			for dst_raw in targets:
				var dst_key := str(dst_raw)
				if not salidas.has(dst_key):
					continue
				var sal: Dictionary = salidas[dst_key]
				var lane := _crear_lane_arco_interseccion(
					"Inter_%s_%s_to_%s" % [inter.name, src_key.replace(":", "_"), dst_key.replace(":", "_")],
					pt_entry, entry_dir,
					sal["pos"], sal["dir"],
					w_in, float(sal["lane_width"]),
					bool(sal["extend_exit"]),
					inter_id, modo_ctrl, prio_brazo, arm_key, traffic_mgr
				)
				if lane:
					resultado.append(lane)
					_registrar_arm(arms_dict, arms_prio, arm_key, lane, prio_brazo)
		elif not (inter.get_meta("conexiones_carriles", {}) as Dictionary).has(src_key):
			# Caso extremo de brazo sin salidas conectadas aún (modo por defecto)
			var lane_stub := _crear_lane_arco_interseccion(
				"Inter_%s_Stub_%s" % [inter.name, src_key.replace(":", "_")],
				pt_entry, entry_dir,
				inter.global_position, entry_dir,
				w_in, w_in,
				false,
				inter_id, modo_ctrl, prio_brazo, arm_key, traffic_mgr
			)
			if lane_stub:
				resultado.append(lane_stub)
				_registrar_arm(arms_dict, arms_prio, arm_key, lane_stub, prio_brazo)

	for ak in arms_dict.keys():
		info["arms"].append({"dir": ak, "prioridad": str(arms_prio.get(ak, modo_ctrl)), "lanes": arms_dict[ak]})
	return {"lanes": resultado, "info": info}


static func _registrar_arm(arms_dict: Dictionary, arms_prio: Dictionary, arm_dir: Vector2, lane: TrafficLane3D, prioridad: String) -> void:
	for k in arms_dict.keys():
		if (k as Vector2).dot(arm_dir) > 0.90:
			arms_dict[k].append(lane)
			return
	arms_dict[arm_dir] = [lane]
	arms_prio[arm_dir] = prioridad


static func _crear_lane_arco_interseccion(
		nombre: String,
		entry: Vector3, entry_dir: Vector3,
		exit_pt: Vector3, exit_dir: Vector3,
		w_in: float, w_out: float,
		extend_exit: bool,
		inter_id: int, modo_ctrl: String, prioridad_brazo: String, arm_dir: Vector2,
		traffic_mgr: TrafficNetworkManager3D) -> TrafficLane3D:
	var pts := calcular_puntos_arco_cruce(entry, entry_dir, exit_pt, exit_dir, w_in, w_out, extend_exit)
	if pts.size() < 2:
		return null

	var lane := TrafficLane3DSc.new()
	lane.name = nombre
	lane.curve = _crear_curva_suave_desde_puntos(pts, false)
	var es_u := entry_dir.normalized().dot(exit_dir.normalized()) < -0.75
	lane.speed_limit = 22.0 if es_u else 34.0
	lane.lane_width = w_in
	lane.lane_type = TrafficLane3DSc.LaneType.RETORNO if es_u else TrafficLane3DSc.LaneType.CRUCE
	lane.set_meta("es_interseccion", true)
	lane.set_meta("cruce_id", inter_id)
	lane.set_meta("control_trafico", modo_ctrl)
	lane.set_meta("prioridad_brazo", prioridad_brazo)
	lane.set_meta("arm_dir", arm_dir)
	traffic_mgr.add_child(lane)
	traffic_mgr.lanes.append(lane)
	traffic_mgr.all_paths.append(lane)
	return lane


static func _obtener_nodos_rotonda(road_container: Node) -> Array[Node3D]:
	var res: Array[Node3D] = []
	for child in road_container.get_children():
		if child is Node3D and child.is_in_group("rotonda_islas"):
			res.append(child as Node3D)
	return res


static func _obtener_nodos_cruce_procedural(road_container: Node) -> Array[Node3D]:
	var res: Array[Node3D] = []
	if road_container == null:
		return res
	for child in road_container.get_children():
		if child is Node3D and child.is_in_group("cruces_procedurales") and not child.is_queued_for_deletion():
			res.append(child as Node3D)
	return res


static func _construir_carriles_cruce_procedural(nodo: Node3D, traffic_mgr: TrafficNetworkManager3D) -> Dictionary:
	var cfg_raw: Dictionary = nodo.get_meta("cruce_proc_config", {}) if nodo.has_meta("cruce_proc_config") else {}
	if cfg_raw.is_empty():
		return {"lanes": [], "info": {}}
	var gen_cruce = preload("res://mundo/editor_mapas/GeneradorCruceProcedural.gd")
	var cfg: Dictionary = gen_cruce.normalizar_config(cfg_raw)
	var ramales: Array = cfg["ramales"]
	if ramales.size() < 2:
		return {"lanes": [], "info": {}}

	var centro: Vector3 = nodo.global_position
	var r_nuc: float = float(cfg["radio_nucleo"])
	var ctrl_global: String = str(cfg.get("control_trafico", "pare"))
	var cruce_id: int = nodo.get_instance_id()
	var lanes_out: Array[TrafficLane3D] = []

	var entradas: Array[Dictionary] = []
	var salidas: Array[Dictionary] = []
	for i in range(ramales.size()):
		var r_d: Dictionary = ramales[i]
		var ang: float = float(r_d["angulo"])
		var ancho: float = float(r_d["ancho"])
		var half_w: float = ancho * 0.5
		var long_r: float = float(r_d.get("longitud", 11.0))
		var ne: int = int(r_d.get("carriles_entrada", 1))
		var ns: int = int(r_d.get("carriles_salida", 1))
		var n_tot: int = maxi(1, ne + ns)
		var w_lane: float = ancho / float(n_tot)
		var rad := Vector3(cos(ang), 0.0, -sin(ang))
		var right := Vector3(sin(ang), 0.0, cos(ang))
		var prio_r: String = str(r_d.get("prioridad", ctrl_global))
		if not (prio_r in ["ninguno", "pare", "ceda", "semaforo"]):
			prio_r = ctrl_global
		var d_ext: float = r_nuc + long_r - 0.5
		var y_lane: float = centro.y + 0.06
		for c in range(ne):
			var lat: float = -half_w + (float(c) + 0.5) * w_lane
			var p_in := Vector3(centro.x + rad.x * d_ext + right.x * lat, y_lane, centro.z + rad.z * d_ext + right.z * lat)
			entradas.append({
				"ramal": i,
				"lane": c,
				"clave": "e_%d_%d" % [i, c],
				"pos": p_in,
				"dir_in": -rad,
				"arm_dir": Vector2(rad.x, rad.z),
				"prioridad": prio_r
			})
		for c in range(ns):
			var lat_s: float = -half_w + (float(ne) + float(c) + 0.5) * w_lane
			var p_out := Vector3(centro.x + rad.x * d_ext + right.x * lat_s, y_lane, centro.z + rad.z * d_ext + right.z * lat_s)
			salidas.append({
				"ramal": i,
				"lane": c,
				"clave": "s_%d_%d" % [i, c],
				"pos": p_out,
				"dir_out": rad
			})

	var mapa_con: Dictionary = nodo.get_meta("conexiones_trafico", {}) if (nodo.has_meta("conexiones_trafico") and nodo.get_meta("conexiones_trafico") is Dictionary) else {}
	var idx_l := 0
	for ent in entradas:
		var r_i: int = int(ent["ramal"])
		var ke_ent := str(ent["clave"])
		var dest_filtro: Array = mapa_con.get(ke_ent, []) if mapa_con.has(ke_ent) else []
		var usar_filtro: bool = mapa_con.has(ke_ent)
		var p0: Vector3 = ent["pos"]
		var d_in: Vector3 = ent["dir_in"]
		for sal in salidas:
			if int(sal["ramal"]) == r_i:
				continue
			if usar_filtro and not (str(sal["clave"]) in dest_filtro):
				continue
			var p2: Vector3 = sal["pos"]
			var d_out: Vector3 = sal["dir_out"]
			if p0.distance_squared_to(p2) < 9.0:
				continue
			var p_mid := Vector3(centro.x, p0.y, centro.z) + (d_in * 0.25 - d_out * 0.25) * r_nuc
			var curve := Curve3D.new()
			curve.bake_interval = 1.5
			var pasos := 8
			for s in range(pasos + 1):
				var t := float(s) / float(pasos)
				var u := 1.0 - t
				var pt := (u * u) * p0 + (2.0 * u * t) * p_mid + (t * t) * p2
				curve.add_point(pt)
			var lane := TrafficLane3D.new()
			lane.name = "CruceProcLane_%s_%d" % [nodo.name, idx_l]
			idx_l += 1
			lane.curve = curve
			lane.speed_limit_kmh = 30.0
			lane.is_active = true
			lane.set_meta("es_interseccion", true)
			lane.set_meta("es_cruce_procedural", true)
			lane.set_meta("cruce_id", cruce_id)
			lane.set_meta("control_trafico", ctrl_global)
			lane.set_meta("prioridad_brazo", str(ent["prioridad"]))
			lane.set_meta("arm_dir", ent["arm_dir"])
			traffic_mgr.add_child(lane)
			lanes_out.append(lane)

	var info := {
		"cruce_id": cruce_id,
		"centro": centro,
		"control": ctrl_global,
		"radio": r_nuc,
		"es_procedural": true
	}
	return {"lanes": lanes_out, "info": info}


static func _construir_carriles_rotonda(isla: Node3D, traffic_mgr: TrafficNetworkManager3D) -> Array[TrafficLane3D]:
	var resultado: Array[TrafficLane3D] = []
	var cfg: Dictionary = isla.get_meta("rotonda_config", {}) if isla.has_meta("rotonda_config") else {}
	var r_anillo := float(cfg.get("radio_anillo", isla.get_meta("radio_anillo", 18.0)))
	var carriles: int = clampi(int(cfg.get("carriles_anillo", isla.get_meta("carriles_anillo", 1))), 1, 4)
	var ancho_carril: float = clampf(float(cfg.get("ancho_carril", isla.get_meta("ancho_carril", 3.8))), 3.0, 4.8)
	var r_in: float = float(cfg.get("radio_in", r_anillo - (float(carriles) * ancho_carril) * 0.5))
	var r_out: float = float(cfg.get("radio_out", r_anillo + (float(carriles) * ancho_carril) * 0.5))
	var ancho_total: float = maxf(3.0, r_out - r_in)
	var centro := isla.global_position
	var n_pts := clampi(int(round(TAU * r_out / 2.8)), 48, 80)

	for c in range(carriles):
		var t_c: float = (float(c) + 0.5) / float(carriles)
		var r_carril: float = r_in + ancho_total * t_c
		var pts := PackedVector3Array()
		# Sentido antihorario alrededor de +Y (circulación por la derecha)
		for i in range(n_pts + 1):
			var ang := -float(i) * (TAU / float(n_pts))
			pts.append(centro + Vector3(cos(ang) * r_carril, 0.05, sin(ang) * r_carril))

		var lane := TrafficLane3DSc.new()
		lane.name = "RotondaRing_%s_C%d" % [isla.name, c + 1]
		lane.curve = _crear_curva_suave_desde_puntos(pts, false)
		lane.speed_limit = 30.0 if c == 0 else 25.0
		lane.lane_width = ancho_carril
		lane.lane_type = TrafficLane3DSc.LaneType.RETORNO
		lane.set_meta("es_rotonda_editor", true)
		lane.set_meta("carril_rotonda_idx", c)
		traffic_mgr.add_child(lane)
		traffic_mgr.lanes.append(lane)
		traffic_mgr.all_paths.append(lane)
		resultado.append(lane)
	return resultado


static func _conectar_red_direccional(
		seg_lanes: Array[TrafficLane3D],
		inter_lanes: Array[TrafficLane3D],
		rotonda_lanes: Array[TrafficLane3D]) -> void:
	# 1. Tramo -> Tramo e Intersección <-> Tramo (conexiones exactas inicio/fin tangentes)
	var todos_abiertos: Array[TrafficLane3D] = []
	todos_abiertos.append_array(seg_lanes)
	todos_abiertos.append_array(inter_lanes)

	for lane_a in todos_abiertos:
		var len_a := lane_a.get_total_length()
		if len_a < 0.5:
			continue
		var fin_a := lane_a.to_global(lane_a.curve.sample_baked(len_a))
		var pre_fin_a := lane_a.to_global(lane_a.curve.sample_baked(maxf(len_a - 2.0, 0.0)))
		var dir_a := (fin_a - pre_fin_a)
		dir_a.y = 0.0
		if dir_a.length_squared() < 0.0001:
			continue
		dir_a = dir_a.normalized()

		for lane_b in todos_abiertos:
			if lane_a == lane_b:
				continue
			# Evitar conectar dos carriles del mismo cruce entre sí
			if bool(lane_a.get_meta("es_interseccion", false)) and bool(lane_b.get_meta("es_interseccion", false)):
				continue
			var len_b := lane_b.get_total_length()
			if len_b < 0.5:
				continue
			var ini_b := lane_b.to_global(lane_b.curve.sample_baked(0.0))
			if fin_a.distance_to(ini_b) > 2.8:
				continue

			var post_ini_b := lane_b.to_global(lane_b.curve.sample_baked(minf(2.0, len_b)))
			var dir_b := (post_ini_b - ini_b)
			dir_b.y = 0.0
			if dir_b.length_squared() < 0.0001:
				continue
			dir_b = dir_b.normalized()

			if dir_a.dot(dir_b) >= 0.45:
				lane_a.connect_to_lane(lane_b)

	# 2. Rotondas procedurales: conectar explícitamente entradas y salidas radiales
	#    con el anillo correspondiente (además de la detección en TrafficNetworkManager3D)
	if not rotonda_lanes.is_empty():
		for rot in rotonda_lanes:
			rot.set_meta("es_rotonda_editor", true)
			var rot_len := rot.get_total_length()
			if rot_len < 10.0:
				continue
			for lane in todos_abiertos:
				var l_len := lane.get_total_length()
				if l_len < 3.0:
					continue
				# Entrada: fin del carril cerca del anillo apuntando hacia él
				var fin_l := lane.to_global(lane.curve.sample_baked(l_len))
				var off_e := rot.curve.get_closest_offset(rot.to_local(fin_l))
				var pt_e := rot.to_global(rot.curve.sample_baked(off_e))
				var d_e := fin_l.distance_to(pt_e)
				if d_e <= 26.0:
					var dir_fin := fin_l - lane.to_global(lane.curve.sample_baked(maxf(l_len - 2.5, 0.0)))
					dir_fin.y = 0.0
					var to_ring := pt_e - fin_l
					to_ring.y = 0.0
					if dir_fin.length_squared() > 0.001 and to_ring.length_squared() > 0.001:
						if dir_fin.normalized().dot(to_ring.normalized()) >= 0.35:
							lane.connect_to_lane(rot)
				# Salida: inicio del carril cerca del anillo apuntando hacia afuera
				var ini_l := lane.to_global(lane.curve.sample_baked(0.0))
				var off_s := rot.curve.get_closest_offset(rot.to_local(ini_l))
				var pt_s := rot.to_global(rot.curve.sample_baked(off_s))
				var d_s := ini_l.distance_to(pt_s)
				if d_s <= 26.0:
					var dir_ini := lane.to_global(lane.curve.sample_baked(minf(2.5, l_len))) - ini_l
					dir_ini.y = 0.0
					var from_ring := ini_l - pt_s
					from_ring.y = 0.0
					if dir_ini.length_squared() > 0.001 and from_ring.length_squared() > 0.001:
						if dir_ini.normalized().dot(from_ring.normalized()) >= 0.35:
							rot.connect_to_lane(lane)


static func _crear_curva_suave_desde_puntos(puntos_mundo: PackedVector3Array, invertir: bool) -> Curve3D:
	var c := Curve3D.new()
	var n := puntos_mundo.size()
	if n < 2:
		return c

	var orden := PackedVector3Array()
	if invertir:
		for i in range(n - 1, -1, -1):
			orden.append(puntos_mundo[i])
	else:
		orden = puntos_mundo

	# Añadir puntos limpios con handles Catmull-Rom suaves para curvatura continua sin esquinas poligonales
	for i in range(orden.size()):
		var p := orden[i]
		var p_prev := orden[i - 1] if i > 0 else p
		var p_next := orden[i + 1] if i < orden.size() - 1 else p
		var tan_suave := (p_next - p_prev)
		var h_in := Vector3.ZERO
		var h_out := Vector3.ZERO
		if i > 0 and i < orden.size() - 1 and tan_suave.length_squared() > 0.0001:
			var t_n := tan_suave.normalized()
			var d_in := p.distance_to(p_prev) * 0.28
			var d_out := p.distance_to(p_next) * 0.28
			h_in = -t_n * d_in
			h_out = t_n * d_out
		c.add_point(p, h_in, h_out)
	c.bake_interval = 0.5
	return c


# ── Utilidades geométricas equivalentes a IntersectionNGon ───────────────────

static func _obtener_facing_borde(edge: RoadPoint, inter: Node3D) -> int:
	# 0 = ORIGIN (prior == inter), 1 = AWAY (next == inter), -1 = invalid
	if edge.get_node_or_null(edge.prior_pt_init) == inter:
		return 0
	if edge.get_node_or_null(edge.next_pt_init) == inter:
		return 1
	return -1


static func _dir_hacia_cruce(edge: RoadPoint, inter: Node3D) -> Vector3:
	var facing := _obtener_facing_borde(edge, inter)
	var v: Vector3 = edge.global_transform.basis.z.normalized()
	if facing == 0:
		v = -v
	return v


static func _pos_parada_carril(edge: RoadPoint, inter: Node3D, lane_index: int) -> Vector3:
	var ref: float = float(edge.get_rev_lane_count()) if edge.alignment == RoadPoint.Alignment.DIVIDER else float(edge.traffic_dir.size()) * 0.5
	var off: float = (float(lane_index) - ref + 0.5) * edge.lane_width
	var perp: Vector3 = edge.global_transform.basis.x.normalized()
	var stop_center := edge.global_transform.origin + _dir_hacia_cruce(edge, inter) * STOP_ROW_SIZE * (edge.lane_width / RoadPoint.DEFAULT_LANE_WIDTH)
	return stop_center + perp * off


static func _carriles_direccionales(edge: RoadPoint, dir: int) -> Array[Dictionary]:
	var rev_count := edge.get_rev_lane_count()
	var result: Array[Dictionary] = []
	for i in range(edge.traffic_dir.size()):
		if edge.traffic_dir[i] != dir:
			continue
		var tag := ("F%d" % (i - rev_count)) if dir == RoadPoint.LaneDir.FORWARD else ("R%d" % (rev_count - 1 - i))
		result.append({"index": i, "tag": tag})
	result.sort_custom(func(a, b): return int(str(a["tag"]).substr(1)) < int(str(b["tag"]).substr(1)))
	return result


static func _computar_primarios_interseccion(edges: Array[RoadPoint], inter: Node3D) -> Array[int]:
	var count := edges.size()
	var prim: Array[int] = []
	prim.resize(count)
	prim.fill(-1)
	for i in range(count):
		if not is_instance_valid(edges[i]) or _obtener_facing_borde(edges[i], inter) == -1:
			continue
		var oi := edges[i].global_transform.origin
		var di := _dir_hacia_cruce(edges[i], inter)
		var best := -1
		var best_loss := INF
		for j in range(count):
			if j == i or not is_instance_valid(edges[j]) or _obtener_facing_borde(edges[j], inter) == -1:
				continue
			var rel := edges[j].global_transform.origin - oi
			var along := rel.dot(di)
			var lateral := (rel - di * along).length() * RoadPoint.DEFAULT_LANE_WIDTH / maxf(edges[i].lane_width, 0.5)
			var dj := _dir_hacia_cruce(edges[j], inter)
			var angle := acos(clampf(-di.dot(dj), -1.0, 1.0))
			var loss := lateral + 15.0 * angle + (1000.0 if along <= 0.0 else 0.0)
			if loss < best_loss:
				best_loss = loss
				best = j
		prim[i] = best
	return prim


static func _es_giro_derecha(edge: RoadPoint, tgt: RoadPoint, ref_edge: RoadPoint, inter: Node3D) -> bool:
	var up := inter.global_transform.basis.y.normalized()
	var ahead := (ref_edge.global_transform.origin - edge.global_transform.origin) if is_instance_valid(ref_edge) else _dir_hacia_cruce(edge, inter)
	var to_tgt := tgt.global_transform.origin - edge.global_transform.origin
	return ahead.signed_angle_to(to_tgt, up) < 0.0
