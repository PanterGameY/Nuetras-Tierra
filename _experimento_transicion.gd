extends SceneTree

var ctrl = null
var frame := 0
const RP = preload("res://addons/road-generator/nodes/road_point.gd")
const R_REV = 0
const F_FWD = 1

func _process(_d: float) -> bool:
	frame += 1
	if ctrl == null:
		ctrl = load("res://mundo/editor_mapas/ControladorCarreteras.gd").new()
		root.add_child(ctrl)
		ctrl.road_container.generate_ai_lanes = true
		return false
	if frame == 3:
		_probar("4->2 sin bias", 0.0)
		return false
	if frame == 5:
		_probar("4->2 bias +3.6 (izq)", 3.6)
		return false
	if frame == 7:
		_probar("4->2 bias -3.6 (der)", -3.6)
		return false
	if frame < 9:
		return false
	quit()
	return true

func _dirs(vals: Array) -> Array[RoadPoint.LaneDir]:
	var out: Array[RoadPoint.LaneDir] = []
	for v in vals:
		out.append(RoadPoint.LaneDir.REVERSE if int(v) == R_REV else RoadPoint.LaneDir.FORWARD)
	return out

func _crear(vals: Array, pos: Vector3, rot_y: float) -> Variant:
	var R = ctrl.road_container
	var rp = RP.new()
	rp.container = R
	R.add_child(rp)
	rp.global_position = pos
	rp.rotation.y = rot_y
	rp.traffic_dir = _dirs(vals)
	rp.lane_width = 3.6
	rp.shoulder_width_l = 1.2
	rp.shoulder_width_r = 1.2
	return rp

func _probar(nombre: String, bias: float) -> void:
	_limpiar()
	var R = ctrl.road_container
	var rp0 = _crear([R_REV, R_REV, F_FWD, F_FWD], Vector3(0, 0, 0), 0.0)
	var rp1 = _crear([R_REV, F_FWD], Vector3(0, 0, 30), PI)
	rp0.lane_bias = bias
	rp0.connect_roadpoint(0, rp1, 1)
	R.update_edges()
	R.rebuild_segments(true)
	var segs = R.get_segments()
	print("=== ", nombre, " | segs: ", segs.size())
	if segs.is_empty():
		return
	var seg = segs[0]
	print("  matched: ", seg._match_lanes())
	_medir_malla(seg, "z=0", 0.2)
	_medir_malla(seg, "z=30", 29.8)
	var bx: Vector3 = rp0.global_transform.basis.x
	for ln in seg.get_lanes():
		var ini: Vector3 = ln.get_lane_start()
		var fin: Vector3 = ln.get_lane_end()
		var oi: float = (ini - rp0.global_position).dot(bx)
		var of: float = (fin - rp0.global_position).dot(bx)
		print("  %s/%s trans=%s x_ini=%.2f x_fin=%.2f" % [ln.lane_prior_tag, ln.lane_next_tag, str(ln.transition), oi, of])

func _medir_malla(seg: Node, etiqueta: String, z_obj: float) -> void:
	var mn := INF
	var mx := -INF
	for ch in seg.get_children():
		if not (ch is MeshInstance3D) or ch.mesh == null:
			continue
		var arrs = ch.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var base: Vector3 = ch.global_position
		for v in verts:
			var w: Vector3 = base + v
			if absf(w.z - z_obj) < 0.9:
				if w.x < mn:
					mn = w.x
				if w.x > mx:
					mx = w.x
	if mn == INF:
		print("  malla %s: sin vertices" % etiqueta)
	else:
		print("  malla %s: x=[%.2f .. %.2f] ancho=%.2f" % [etiqueta, mn, mx, mx - mn])

func _limpiar() -> void:
	var R = ctrl.road_container
	for obj in R.get_roadpoints():
		obj.queue_free()
	for s in R.get_segments():
		s.queue_free()
