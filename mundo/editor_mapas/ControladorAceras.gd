class_name ControladorAceras
extends Node3D

# ═══════════════════════════════════════════════════════════════════════
# ControladorAceras.gd — Editor interactivo de aceras adaptadas a la via
# ═══════════════════════════════════════════════════════════════════════
# · Selecciona un RoadPoint -> aparece boton 3D "CREAR ACERA".
# · Crea una vista previa ligera (sin colision) con 3 flechas 3D:
#     - Flecha Adelante (verde/ambar): arrastrar largo hacia adelante
#     - Flecha Atras (verde/ambar): arrastrar largo hacia atras
#     - Flecha Ancho (cian): arrastrar ancho hacia afuera
# · Al pulsar LISTO: genera malla final detallada + colision StaticBody3D.
# ═══════════════════════════════════════════════════════════════════════

signal acera_estado_cambiado(estado: Dictionary)
signal acera_seleccionada_punto(rp: RoadPoint)

const RUTA_TEX_BASE := "res://recursos/texturas/mapas/02_vias_urbanismo/aceras_bordillos/acera_%s_%s.png"

enum FlechaActiva { NINGUNA = -1, ADELANTE = 0, ATRAS = 1, ANCHO = 2 }

const ESTILOS := ["concreto_latino", "adoquin_latino", "franja_verde_latino", "granito_latino"]

var road_container: Node3D = null
var controlador_carreteras: Node = null
var controlador_equipamiento: Node = null

var modo_activo: bool = false
var _punto_ancla: RoadPoint = null
var _en_edicion: bool = false

var _estilo_idx: int = 0
var _lado_izquierda: bool = false # false = Derecha, true = Izquierda
var _ancho: float = 2.0
var _altura: float = 0.18
var _largo_adelante: float = 5.0
var _largo_atras: float = 5.0

var _contenedor_aceras: Node3D = null
var _contenedor_puntos_vis: Node3D = null
var _nodo_preview: Node3D = null
var _mesh_preview: MeshInstance3D = null
var _gizmo_root: Node3D = null
var _flecha_adelante: Node3D = null
var _flecha_atras: Node3D = null
var _flecha_ancho: Node3D = null

var _flecha_arrastrando: int = FlechaActiva.NINGUNA
var _pos_base_arrastre: Vector3 = Vector3.ZERO
var _dir_arrastre: Vector3 = Vector3.FORWARD
var _valor_inicial_arrastre: float = 0.0

var _pos_extremo_adelante: Vector3 = Vector3.ZERO
var _pos_extremo_atras: Vector3 = Vector3.ZERO
var _pos_extremo_ancho: Vector3 = Vector3.ZERO
var _dir_adelante: Vector3 = Vector3.FORWARD
var _dir_atras: Vector3 = Vector3.BACK
var _dir_ancho: Vector3 = Vector3.RIGHT

var _aceras_finalizadas: Array[Dictionary] = []
var _cache_texturas: Dictionary = {}


func _ready() -> void:
	_asegurar_contenedores()
	_construir_flechas_gizmo()
	_ocultar_flechas()


func _asegurar_contenedores() -> void:
	if not is_instance_valid(_contenedor_aceras):
		_contenedor_aceras = Node3D.new()
		_contenedor_aceras.name = "AcerasManuales"
		add_child(_contenedor_aceras)
	if not is_instance_valid(_contenedor_puntos_vis):
		_contenedor_puntos_vis = Node3D.new()
		_contenedor_puntos_vis.name = "PuntosViaAceras"
		add_child(_contenedor_puntos_vis)
	if not is_instance_valid(_nodo_preview):
		_nodo_preview = Node3D.new()
		_nodo_preview.name = "AceraPreview"
		add_child(_nodo_preview)
	if not is_instance_valid(_mesh_preview):
		_mesh_preview = MeshInstance3D.new()
		_mesh_preview.name = "MeshPreview"
		_mesh_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_nodo_preview.add_child(_mesh_preview)
	if not is_instance_valid(_gizmo_root):
		_gizmo_root = Node3D.new()
		_gizmo_root.name = "GizmoFlechasAcera"
		add_child(_gizmo_root)


func _construir_flecha_3d(nombre: String, color: Color) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.65
	mat.roughness = 0.28
	mat.no_depth_test = true
	mat.render_priority = 12

	# Vastago apuntando en +Z local
	var vastago := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.16
	cm.bottom_radius = 0.16
	cm.height = 2.0
	vastago.mesh = cm
	vastago.rotation_degrees.x = 90.0
	vastago.position = Vector3(0.0, 0.0, 1.0)
	vastago.material_override = mat
	vastago.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(vastago)

	# Punta conica
	var punta := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.0
	pm.bottom_radius = 0.50
	pm.height = 1.2
	punta.mesh = pm
	punta.rotation_degrees.x = 90.0
	punta.position = Vector3(0.0, 0.0, 2.4)
	punta.material_override = mat
	punta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(punta)

	# Disco base para facilitar seleccion tactil
	var disco := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.42
	dm.bottom_radius = 0.42
	dm.height = 0.12
	disco.mesh = dm
	disco.material_override = mat
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(disco)
	return n


func _construir_flechas_gizmo() -> void:
	if not is_instance_valid(_gizmo_root):
		return
	if not is_instance_valid(_flecha_adelante):
		_flecha_adelante = _construir_flecha_3d("FlechaAdelante", Color(0.95, 0.72, 0.22))
		_gizmo_root.add_child(_flecha_adelante)
	if not is_instance_valid(_flecha_atras):
		_flecha_atras = _construir_flecha_3d("FlechaAtras", Color(0.95, 0.72, 0.22))
		_gizmo_root.add_child(_flecha_atras)
	if not is_instance_valid(_flecha_ancho):
		_flecha_ancho = _construir_flecha_3d("FlechaAncho", Color(0.22, 0.85, 1.0))
		_gizmo_root.add_child(_flecha_ancho)


func _ocultar_flechas() -> void:
	if is_instance_valid(_gizmo_root):
		_gizmo_root.visible = false
	_flecha_arrastrando = FlechaActiva.NINGUNA


# ═══════════════════════════════════════════════════════════════════════
# API publica para EditorMapas y UIEditorMapas
# ═══════════════════════════════════════════════════════════════════════

func _refrescar_marcadores_puntos_via() -> void:
	_asegurar_contenedores()
	for h in _contenedor_puntos_vis.get_children():
		_contenedor_puntos_vis.remove_child(h)
		h.queue_free()
	if not modo_activo or not road_container or not is_instance_valid(road_container):
		return
	var mat_pt := StandardMaterial3D.new()
	mat_pt.albedo_color = Color(0.95, 0.72, 0.22, 0.92)
	mat_pt.emission_enabled = true
	mat_pt.emission = Color(0.95, 0.72, 0.22)
	mat_pt.emission_energy_multiplier = 1.45
	mat_pt.no_depth_test = true
	mat_pt.render_priority = 10

	var mat_sel := StandardMaterial3D.new()
	mat_sel.albedo_color = Color(0.22, 0.90, 1.0, 0.98)
	mat_sel.emission_enabled = true
	mat_sel.emission = Color(0.22, 0.90, 1.0)
	mat_sel.emission_energy_multiplier = 1.9
	mat_sel.no_depth_test = true
	mat_sel.render_priority = 11

	var sphere := SphereMesh.new()
	sphere.radius = 0.78
	sphere.height = 1.56
	sphere.radial_segments = 12
	sphere.rings = 6

	for h in road_container.get_children():
		if h is RoadPoint and is_instance_valid(h):
			var rp := h as RoadPoint
			var mi := MeshInstance3D.new()
			mi.mesh = sphere
			mi.material_override = mat_sel if rp == _punto_ancla else mat_pt
			mi.position = rp.global_position + Vector3(0.0, 0.95, 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_contenedor_puntos_vis.add_child(mi)

func activar_modo_aceras(activo: bool) -> void:
	modo_activo = activo
	if not activo:
		cancelar_edicion()
		_punto_ancla = null
		acera_seleccionada_punto.emit(null)
	_refrescar_marcadores_puntos_via()
	_emitir_estado()


func seleccionar_punto(rp: RoadPoint) -> void:
	if not is_instance_valid(rp):
		return
	_punto_ancla = rp
	_refrescar_marcadores_puntos_via()
	acera_seleccionada_punto.emit(rp)
	_emitir_estado()


func obtener_punto_ancla() -> RoadPoint:
	return _punto_ancla if is_instance_valid(_punto_ancla) else null


func esta_en_edicion() -> bool:
	return _en_edicion


func es_punto_cruce_seleccionado() -> bool:
	return is_instance_valid(_punto_ancla) and _es_nodo_cruce(_punto_ancla)

func crear_acera_en_punto_actual() -> bool:
	if not is_instance_valid(_punto_ancla):
		return false
	if _es_nodo_cruce(_punto_ancla):
		return adaptar_aceras_en_cruce_actual()
	_en_edicion = true
	_largo_adelante = 5.0
	_largo_atras = 5.0
	_reconstruir_preview()
	_emitir_estado()
	return true

func adaptar_aceras_en_cruce_actual() -> bool:
	if not is_instance_valid(_punto_ancla) or not _es_nodo_cruce(_punto_ancla):
		return false
	var datos := {
		"tipo": "cruce",
		"ancla": _punto_ancla.name,
		"ancho": snappedf(_ancho, 0.05),
		"altura": snappedf(_altura, 0.02),
		"estilo": _estilo_idx
	}
	var nodo := _construir_aceras_cruce(datos)
	if nodo:
		_aceras_finalizadas.append(datos)
		_emitir_estado()
		return true
	return false

func _construir_aceras_cruce(datos: Dictionary) -> Node3D:
	if not road_container or not is_instance_valid(road_container):
		return null
	var rp := road_container.get_node_or_null(str(datos.get("ancla", ""))) as RoadPoint
	if not is_instance_valid(rp):
		return null
	var ancho_c := float(datos.get("ancho", 2.0))
	var altura_c := float(datos.get("altura", 0.18))
	var mat_fin := _obtener_material_acera(int(datos.get("estilo", 0)), false)

	# Recolectar brazos salientes del cruce y ordenarlos angularmente
	var brazos: Array[Dictionary] = []
	for n in road_container.get_children():
		if n is Node3D and "start_point" in n and "end_point" in n:
			var sp: RoadPoint = n.get("start_point") as RoadPoint
			var ep: RoadPoint = n.get("end_point") as RoadPoint
			if sp != rp and ep != rp:
				continue
			var otro: RoadPoint = ep if sp == rp else sp
			if not is_instance_valid(otro):
				continue
			var dir := (otro.global_position - rp.global_position)
			dir.y = 0.0
			if dir.length_squared() < 0.01:
				continue
			dir = dir.normalized()
			var half_w := _obtener_offset_borde(n as Node3D, rp, false)
			brazos.append({
				"ang": atan2(dir.x, dir.z),
				"dir": dir,
				"half_w": half_w
			})
	if brazos.size() < 2:
		return null
	brazos.sort_custom(func(a, b): return float(a["ang"]) < float(b["ang"]))

	var root_cruce := Node3D.new()
	root_cruce.name = "AcerasCruce_%s_%d" % [rp.name, _contenedor_aceras.get_child_count() + 1]
	var base_y := rp.global_position.y
	var n_brazos := brazos.size()
	var radio_esquina := 3.2
	var retroceso := 7.0

	for i in range(n_brazos):
		var a: Dictionary = brazos[i]
		var b: Dictionary = brazos[(i + 1) % n_brazos]
		var da: Vector3 = a["dir"]
		var db: Vector3 = b["dir"]
		var wa: float = float(a["half_w"])
		var wb: float = float(b["half_w"])
		# Normales hacia el interior de la esquina entre brazo A y brazo B
		var na := Vector3(da.z, 0.0, -da.x)
		if na.dot(db) < 0.0:
			na = -na
		var nb := Vector3(db.z, 0.0, -db.x)
		if nb.dot(da) < 0.0:
			nb = -nb

		var p_a_end := Vector3(rp.global_position.x, base_y, rp.global_position.z) + da * (wb + retroceso) + na * wa
		var p_b_end := Vector3(rp.global_position.x, base_y, rp.global_position.z) + db * (wa + retroceso) + nb * wb
		var p_a_tan := Vector3(rp.global_position.x, base_y, rp.global_position.z) + da * (wb + radio_esquina) + na * wa
		var p_b_tan := Vector3(rp.global_position.x, base_y, rp.global_position.z) + db * (wa + radio_esquina) + nb * wb
		var p_corner := Vector3(rp.global_position.x, base_y, rp.global_position.z) + na * wa + nb * wb

		var est_esq: Array[Dictionary] = []
		var pts_raw: Array[Vector3] = [p_a_end]
		for k in range(1, 7):
			var t := float(k) / 6.0
			var omt := 1.0 - t
			pts_raw.append(p_a_tan * (omt * omt) + p_corner * (2.0 * omt * t) + p_b_tan * (t * t))
		pts_raw.append(p_b_end)

		var s_acc := 0.0
		for k in range(pts_raw.size()):
			if k > 0:
				s_acc += pts_raw[k].distance_to(pts_raw[k - 1])
			var p_prev: Vector3 = pts_raw[maxi(0, k - 1)]
			var p_next: Vector3 = pts_raw[mini(pts_raw.size() - 1, k + 1)]
			var tang := (p_next - p_prev).normalized()
			if tang.is_zero_approx():
				tang = da
			var lat_out := Vector3(tang.z, 0.0, -tang.x)
			# Apuntar siempre hacia afuera de las calzadas (alejandose del centro del cruce)
			if lat_out.dot((pts_raw[k] - Vector3(rp.global_position.x, base_y, rp.global_position.z))) < 0.0:
				lat_out = -lat_out
			est_esq.append({
				"s": s_acc,
				"e": pts_raw[k],
				"lat": lat_out,
				"fwd": tang
			})

		var mesh_esq := _generar_array_mesh(est_esq, ancho_c, altura_c, mat_fin, true)
		if mesh_esq and mesh_esq.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh_esq
			root_cruce.add_child(mi)
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var sh := mesh_esq.create_trimesh_shape()
			if sh:
				cs.shape = sh
				sb.add_child(cs)
				root_cruce.add_child(sb)

	_asegurar_contenedores()
	_contenedor_aceras.add_child(root_cruce)
	return root_cruce


func configurar_estilo(idx: int) -> void:
	_estilo_idx = clampi(idx, 0, ESTILOS.size() - 1)
	if _en_edicion:
		_reconstruir_preview()
	_emitir_estado()


func configurar_lado(es_izquierda: bool) -> void:
	_lado_izquierda = es_izquierda
	if _en_edicion:
		_reconstruir_preview()
	_emitir_estado()


func configurar_ancho(nuevo_ancho: float) -> void:
	_ancho = clampf(nuevo_ancho, 0.8, 8.0)
	if _en_edicion:
		_reconstruir_preview()
	_emitir_estado()


func configurar_altura(nueva_altura: float) -> void:
	_altura = clampf(nueva_altura, 0.10, 0.40)
	if _en_edicion:
		_reconstruir_preview()
	_emitir_estado()


func cancelar_edicion() -> void:
	_en_edicion = false
	_flecha_arrastrando = FlechaActiva.NINGUNA
	if is_instance_valid(_mesh_preview):
		_mesh_preview.mesh = null
	_ocultar_flechas()
	_emitir_estado()


func finalizar_acera() -> bool:
	if not _en_edicion or not is_instance_valid(_punto_ancla):
		return false
	var datos := {
		"ancla": _punto_ancla.name,
		"lado_izq": _lado_izquierda,
		"ancho": snappedf(_ancho, 0.05),
		"altura": snappedf(_altura, 0.02),
		"largo_adelante": snappedf(_largo_adelante, 0.1),
		"largo_atras": snappedf(_largo_atras, 0.1),
		"estilo": _estilo_idx
	}
	var nodo := _construir_acera_final(datos)
	if nodo:
		_aceras_finalizadas.append(datos)
	cancelar_edicion()
	return nodo != null


func obtener_estado() -> Dictionary:
	return {
		"en_edicion": _en_edicion,
		"tiene_punto": is_instance_valid(_punto_ancla),
		"punto_nombre": _punto_ancla.name if is_instance_valid(_punto_ancla) else "",
		"estilo": _estilo_idx,
		"lado_izq": _lado_izquierda,
		"ancho": _ancho,
		"altura": _altura,
		"largo_adelante": _largo_adelante,
		"largo_atras": _largo_atras,
		"largo_total": _largo_adelante + _largo_atras
	}


func _emitir_estado() -> void:
	acera_estado_cambiado.emit(obtener_estado())


# ═══════════════════════════════════════════════════════════════════════
# Picking y arrastre de las 3 flechas 3D
# ═══════════════════════════════════════════════════════════════════════

func detectar_flecha_por_rayo(ray_orig: Vector3, ray_dir: Vector3, radio: float = 2.4) -> int:
	if not _en_edicion or not is_instance_valid(_gizmo_root) or not _gizmo_root.visible:
		return FlechaActiva.NINGUNA
	var dir_n := ray_dir.normalized()
	var mejor := FlechaActiva.NINGUNA
	var mejor_d := radio
	var candidatos := [
		{"id": FlechaActiva.ADELANTE, "pos": _pos_extremo_adelante + _dir_adelante * 1.3},
		{"id": FlechaActiva.ATRAS, "pos": _pos_extremo_atras + _dir_atras * 1.3},
		{"id": FlechaActiva.ANCHO, "pos": _pos_extremo_ancho + _dir_ancho * 1.3}
	]
	for c in candidatos:
		var p: Vector3 = c["pos"]
		var v := p - ray_orig
		var proj := v.dot(dir_n)
		if proj < 0.0:
			continue
		var closest := ray_orig + dir_n * proj
		var dist := closest.distance_to(p)
		if dist < mejor_d:
			mejor_d = dist
			mejor = int(c["id"])
	return mejor


func iniciar_arrastre_flecha(flecha_id: int, pos_mundo: Vector3) -> bool:
	if flecha_id == FlechaActiva.NINGUNA or not _en_edicion:
		return false
	_flecha_arrastrando = flecha_id
	_pos_base_arrastre = pos_mundo
	match flecha_id:
		FlechaActiva.ADELANTE:
			_dir_arrastre = _dir_adelante
			_valor_inicial_arrastre = _largo_adelante
		FlechaActiva.ATRAS:
			_dir_arrastre = _dir_atras
			_valor_inicial_arrastre = _largo_atras
		FlechaActiva.ANCHO:
			_dir_arrastre = _dir_ancho
			_valor_inicial_arrastre = _ancho
	return true


func arrastrar_flecha(pos_mundo: Vector3) -> void:
	if _flecha_arrastrando == FlechaActiva.NINGUNA or not _en_edicion:
		return
	var delta_proj := (pos_mundo - _pos_base_arrastre).dot(_dir_arrastre)
	match _flecha_arrastrando:
		FlechaActiva.ADELANTE:
			_largo_adelante = clampf(_valor_inicial_arrastre + delta_proj, 1.0, 260.0)
		FlechaActiva.ATRAS:
			_largo_atras = clampf(_valor_inicial_arrastre + delta_proj, 1.0, 260.0)
		FlechaActiva.ANCHO:
			_ancho = clampf(_valor_inicial_arrastre + delta_proj, 0.8, 8.0)
	_reconstruir_preview()
	_emitir_estado()


func terminar_arrastre_flecha() -> void:
	_flecha_arrastrando = FlechaActiva.NINGUNA


func esta_arrastrando_flecha() -> bool:
	return _flecha_arrastrando != FlechaActiva.NINGUNA


# ═══════════════════════════════════════════════════════════════════════
# Muestreo continuo sobre la curva de la carretera
# ═══════════════════════════════════════════════════════════════════════

func _obtener_segmento_desde_rp(rp: RoadPoint, hacia_adelante: bool) -> Node3D:
	if not is_instance_valid(rp):
		return null
	if hacia_adelante and is_instance_valid(rp.next_seg):
		return rp.next_seg as Node3D
	if not hacia_adelante and is_instance_valid(rp.prior_seg):
		return rp.prior_seg as Node3D
	return null


func _obtener_curva_seg(seg: Node3D) -> Curve3D:
	if controlador_equipamiento and controlador_equipamiento.has_method("_obtener_curva_segmento"):
		return controlador_equipamiento.call("_obtener_curva_segmento", seg)
	if is_instance_valid(seg) and "curve" in seg:
		return seg.curve as Curve3D
	return null


func _obtener_offset_borde(seg: Node3D, rp: RoadPoint, es_izq: bool) -> float:
	if controlador_equipamiento and controlador_equipamiento.has_method("_obtener_offset_borde_calzada"):
		return float(controlador_equipamiento.call("_obtener_offset_borde_calzada", seg, rp, es_izq))
	if is_instance_valid(rp):
		var lw := rp.lane_width if "lane_width" in rp else 3.5
		var lanes := rp.lanes.size() if "lanes" in rp else 2
		var sh := (rp.shoulder_width_l if es_izq else rp.shoulder_width_r) if "shoulder_width_l" in rp else 0.5
		return (float(lanes) * lw) * 0.5 + sh
	return 4.0


func _es_nodo_cruce(rp: RoadPoint) -> bool:
	if not is_instance_valid(rp):
		return false
	if rp.has_method("is_junction") and bool(rp.call("is_junction")):
		return true
	# Contar cuantos RoadSegment distintos tocan este punto o uno muy cercano (< 6m)
	if not road_container or not is_instance_valid(road_container):
		return false
	var conteo := 0
	for n in road_container.get_children():
		if n is Node3D and "start_point" in n and "end_point" in n:
			var sp: Node = n.get("start_point")
			var ep: Node = n.get("end_point")
			if sp == rp or ep == rp:
				conteo += 1
				if conteo >= 3:
					return true
	return false


func _muestrear_rama(rp_inicio: RoadPoint, hacia_adelante: bool, largo_max: float, paso_m: float, es_izq: bool) -> Array[Dictionary]:
	var pts: Array[Dictionary] = []
	var dist_acc := 0.0
	var rp_act := rp_inicio
	var visitados: Dictionary = {}
	var fwd_ref_rama := Vector3.ZERO
	while is_instance_valid(rp_act) and dist_acc < largo_max:
		# Si llegamos a un cruce/interseccion despues de arrancar, detener limpiamente antes de invadir la otra via
		if rp_act != rp_inicio and _es_nodo_cruce(rp_act):
			break
		visitados[rp_act.get_instance_id()] = true
		var seg := _obtener_segmento_desde_rp(rp_act, hacia_adelante)
		if not is_instance_valid(seg):
			break
		var curve := _obtener_curva_seg(seg)
		if not curve:
			break
		var clen := curve.get_baked_length()
		if clen < 0.2:
			break
		var sp: RoadPoint = seg.get("start_point") as RoadPoint
		var ep: RoadPoint = seg.get("end_point") as RoadPoint
		var desde_start: bool = (rp_act == sp)
		var sig_rp_check: RoadPoint = ep if desde_start else sp
		var margen_cruce := 0.0
		if is_instance_valid(sig_rp_check) and _es_nodo_cruce(sig_rp_check):
			# Recortar la acera antes de la boca del cruce para no cruzar la calle perpendicular
			margen_cruce = maxf(4.5, _obtener_offset_borde(seg, sig_rp_check, es_izq) * 0.9)
		var clen_util := maxf(0.0, clen - margen_cruce)
		if clen_util < 0.5:
			break

		var w_sp := _obtener_offset_borde(seg, sp, es_izq)
		var w_ep := _obtener_offset_borde(seg, ep, es_izq)
		var restante := largo_max - dist_acc
		var tramo := minf(clen_util, restante)
		var n_pasos := maxi(1, int(ceil(tramo / maxf(0.5, paso_m))))
		var en_arbol: bool = seg.is_inside_tree()

		var corto_por_curva := false
		for k in range(n_pasos + 1):
			if k == 0 and not pts.is_empty():
				continue
			var d_local := (float(k) / float(n_pasos)) * tramo
			var s_curve := d_local if desde_start else (clen - d_local)
			s_curve = clampf(s_curve, 0.0, clen)
			var t_seg := s_curve / maxf(clen, 0.001)
			var c: Vector3 = seg.to_global(curve.sample_baked(s_curve)) if en_arbol else (seg.position + curve.sample_baked(s_curve))
			var p_prev: Vector3 = seg.to_global(curve.sample_baked(maxf(s_curve - 0.5, 0.0))) if en_arbol else (seg.position + curve.sample_baked(maxf(s_curve - 0.5, 0.0)))
			var p_next: Vector3 = seg.to_global(curve.sample_baked(minf(s_curve + 0.5, clen))) if en_arbol else (seg.position + curve.sample_baked(minf(s_curve + 0.5, clen)))
			var fwd_curva: Vector3 = (p_next - p_prev).normalized()
			if fwd_curva.is_zero_approx() or absf(fwd_curva.dot(Vector3.UP)) > 0.96:
				fwd_curva = rp_act.global_transform.basis.z.normalized()
			# Alinear siempre la tangente al sentido de avance del camino (evita que la acera salte de lado)
			var fwd_avance := fwd_curva if desde_start else -fwd_curva
			if not fwd_ref_rama.is_zero_approx() and fwd_avance.dot(fwd_ref_rama) < 0.35:
				# Giro demasiado brusco (>70°): detener limpio como esquina
				corto_por_curva = true
				break
			fwd_ref_rama = fwd_avance
			# Para el lado izq/der usar siempre el sentido global de la rama (+ adelante / - atras)
			var fwd_lado := fwd_avance if hacia_adelante else -fwd_avance
			var right_vec := Vector3.UP.cross(fwd_lado).normalized()
			if right_vec.is_zero_approx():
				right_vec = Vector3.RIGHT
			var lat := -right_vec if es_izq else right_vec
			var dist_e := lerpf(w_sp, w_ep, t_seg)
			pts.append({
				"s": dist_acc + d_local,
				"e": c + lat * dist_e,
				"lat": lat,
				"fwd": fwd_lado
			})
		if corto_por_curva or margen_cruce > 0.0:
			break
		dist_acc += tramo
		var sig_rp: RoadPoint = ep if desde_start else sp
		if not is_instance_valid(sig_rp) or visitados.has(sig_rp.get_instance_id()):
			break
		rp_act = sig_rp
	return pts


func _muestrear_acera_completa(rp_ancla: RoadPoint, largo_ad: float, largo_at: float, es_izq: bool, paso_m: float) -> Array[Dictionary]:
	var rama_at := _muestrear_rama(rp_ancla, false, largo_at, paso_m, es_izq)
	var rama_ad := _muestrear_rama(rp_ancla, true, largo_ad, paso_m, es_izq)
	var out: Array[Dictionary] = []

	# Invertir rama trasera para ir de atras -> ancla -> adelante
	for i in range(rama_at.size() - 1, -1, -1):
		var d: Dictionary = rama_at[i].duplicate()
		d["s"] = -float(d["s"])
		out.append(d)
	for i in range(rama_ad.size()):
		if i == 0 and not out.is_empty():
			continue
		out.append(rama_ad[i])

	# Respaldo recto usando la orientacion del RoadPoint si no tiene segmentos conectados
	if out.size() < 2 and is_instance_valid(rp_ancla):
		var fwd := rp_ancla.global_transform.basis.z.normalized()
		if fwd.is_zero_approx():
			fwd = Vector3.FORWARD
		var right_vec := Vector3.UP.cross(fwd).normalized()
		var lat := -right_vec if es_izq else right_vec
		var off_w := _obtener_offset_borde(null, rp_ancla, es_izq)
		var base := rp_ancla.global_position + lat * off_w
		out = [
			{"s": -largo_at, "e": base - fwd * largo_at, "lat": lat, "fwd": fwd},
			{"s": 0.0, "e": base, "lat": lat, "fwd": fwd},
			{"s": largo_ad, "e": base + fwd * largo_ad, "lat": lat, "fwd": fwd}
		]
	return out


# ═══════════════════════════════════════════════════════════════════════
# Generacion de malla (Vista previa ligera vs Final con colision)
# ═══════════════════════════════════════════════════════════════════════

func _obtener_material_acera(estilo_idx: int, es_preview: bool) -> StandardMaterial3D:
	var nombre_est: String = ESTILOS[clampi(estilo_idx, 0, ESTILOS.size() - 1)]
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if es_preview:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.96, 0.86, 0.90)
	else:
		mat.albedo_color = Color(0.96, 0.96, 0.96)
	mat.roughness = 0.48 if nombre_est == "granito_latino" else 0.82
	if nombre_est == "granito_latino":
		mat.metallic = 0.14

	var ruta_alb := RUTA_TEX_BASE % [nombre_est, "albedo"]
	var ruta_nrm := RUTA_TEX_BASE % [nombre_est, "normal"]
	if not _cache_texturas.has(ruta_alb) and ResourceLoader.exists(ruta_alb):
		_cache_texturas[ruta_alb] = load(ruta_alb)
	if not _cache_texturas.has(ruta_nrm) and ResourceLoader.exists(ruta_nrm):
		_cache_texturas[ruta_nrm] = load(ruta_nrm)
	if _cache_texturas.has(ruta_alb):
		mat.albedo_texture = _cache_texturas[ruta_alb]
	if _cache_texturas.has(ruta_nrm):
		mat.normal_enabled = true
		mat.normal_scale = 1.85
		mat.normal_texture = _cache_texturas[ruta_nrm]
	return mat


func _generar_array_mesh(estaciones: Array[Dictionary], ancho: float, altura: float, mat: Material, detallado: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(estaciones.size() - 1):
		var a: Dictionary = estaciones[i]
		var b: Dictionary = estaciones[i + 1]
		var e0: Vector3 = a["e"]
		var e1: Vector3 = b["e"]
		var lat0: Vector3 = a["lat"]
		var lat1: Vector3 = b["lat"]
		var v0 := float(a["s"]) * 0.32
		var v1 := float(b["s"]) * 0.32

		# Cara frontal del sardinel (subida vertical desde el asfalto)
		var b0 := e0
		var b1 := e1
		var t0_in := e0 + Vector3(0.0, altura, 0.0)
		var t1_in := e1 + Vector3(0.0, altura, 0.0)
		var t0_out := e0 + lat0 * ancho + Vector3(0.0, altura - 0.015, 0.0)
		var t1_out := e1 + lat1 * ancho + Vector3(0.0, altura - 0.015, 0.0)

		_add_quad(st, b0, b1, t1_in, t0_in, Vector2(0.0, v0), Vector2(0.0, v1), Vector2(0.18, v1), Vector2(0.18, v0))
		_add_quad(st, t0_in, t1_in, t1_out, t0_out, Vector2(0.18, v0), Vector2(0.18, v1), Vector2(0.92, v1), Vector2(0.92, v0))

		if detallado:
			# Faldon trasero para enterrar limpio en el terreno
			var f0 := e0 + lat0 * (ancho + 0.08) + Vector3(0.0, -0.35, 0.0)
			var f1 := e1 + lat1 * (ancho + 0.08) + Vector3(0.0, -0.35, 0.0)
			_add_quad(st, t0_out, t1_out, f1, f0, Vector2(0.92, v0), Vector2(0.92, v1), Vector2(1.0, v1), Vector2(1.0, v0))

	st.generate_normals()
	var mesh := st.commit()
	if mesh and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	return mesh


func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2) -> void:
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv1); st.add_vertex(p1)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv3); st.add_vertex(p3)


func _reconstruir_preview() -> void:
	if not is_instance_valid(_punto_ancla):
		return
	_asegurar_contenedores()
	var est := _muestrear_acera_completa(_punto_ancla, _largo_adelante, _largo_atras, _lado_izquierda, 2.2)
	if est.size() < 2:
		return
	var mat_prev := _obtener_material_acera(_estilo_idx, true)
	_mesh_preview.mesh = _generar_array_mesh(est, _ancho, _altura, mat_prev, false)

	# Actualizar posiciones y orientaciones de las 3 flechas 3D
	var st_ini: Dictionary = est[0]
	var st_fin: Dictionary = est[est.size() - 1]
	var st_mid: Dictionary = est[est.size() / 2]

	var dir_ad: Vector3 = (est[est.size() - 1]["e"] - est[maxi(0, est.size() - 2)]["e"]).normalized()
	if dir_ad.is_zero_approx():
		dir_ad = Vector3.FORWARD
	var dir_at: Vector3 = (est[0]["e"] - est[mini(1, est.size() - 1)]["e"]).normalized()
	if dir_at.is_zero_approx():
		dir_at = -dir_ad
	var dir_an: Vector3 = (st_mid["lat"] as Vector3).normalized()

	_dir_adelante = dir_ad
	_dir_atras = dir_at
	_dir_ancho = dir_an

	_pos_extremo_adelante = (st_fin["e"] as Vector3) + dir_an * (_ancho * 0.5) + Vector3(0.0, _altura + 0.35, 0.0)
	_pos_extremo_atras = (st_ini["e"] as Vector3) + dir_an * (_ancho * 0.5) + Vector3(0.0, _altura + 0.35, 0.0)
	_pos_extremo_ancho = (st_mid["e"] as Vector3) + dir_an * _ancho + Vector3(0.0, _altura + 0.35, 0.0)

	_gizmo_root.visible = true
	_orientar_flecha(_flecha_adelante, _pos_extremo_adelante, _dir_adelante)
	_orientar_flecha(_flecha_atras, _pos_extremo_atras, _dir_atras)
	_orientar_flecha(_flecha_ancho, _pos_extremo_ancho, _dir_ancho)


func _orientar_flecha(flecha: Node3D, pos: Vector3, dir: Vector3) -> void:
	if not is_instance_valid(flecha):
		return
	var d := dir.normalized()
	if d.is_zero_approx():
		return
	flecha.global_position = pos
	flecha.look_at(pos + d, Vector3.UP)
	# El cono/vastago apunta en +Z local, look_at apunta -Z
	flecha.rotate_object_local(Vector3.UP, PI)


func _construir_acera_final(datos: Dictionary) -> Node3D:
	if not road_container or not is_instance_valid(road_container):
		return null
	var rp := road_container.get_node_or_null(str(datos.get("ancla", ""))) as RoadPoint
	if not is_instance_valid(rp):
		return null
	var est := _muestrear_acera_completa(
		rp,
		float(datos.get("largo_adelante", 5.0)),
		float(datos.get("largo_atras", 5.0)),
		bool(datos.get("lado_izq", false)),
		1.0
	)
	if est.size() < 2:
		return null
	var mat_fin := _obtener_material_acera(int(datos.get("estilo", 0)), false)
	var mesh_fin := _generar_array_mesh(est, float(datos.get("ancho", 2.0)), float(datos.get("altura", 0.18)), mat_fin, true)

	var root_acera := Node3D.new()
	root_acera.name = "AceraManual_%s_%d" % [rp.name, _contenedor_aceras.get_child_count() + 1]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh_fin
	root_acera.add_child(mi)

	# Colision estatica solo al finalizar (evita congelamientos durante arrastre)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := mesh_fin.create_trimesh_shape()
	if shape:
		cs.shape = shape
		sb.add_child(cs)
		root_acera.add_child(sb)

	_asegurar_contenedores()
	_contenedor_aceras.add_child(root_acera)
	return root_acera


# ═══════════════════════════════════════════════════════════════════════
# Serializacion (.ntmap)
# ═══════════════════════════════════════════════════════════════════════

func serializar_aceras() -> Array:
	return _aceras_finalizadas.duplicate(true)


func deserializar_aceras(datos: Array) -> void:
	_aceras_finalizadas.clear()
	_asegurar_contenedores()
	for h in _contenedor_aceras.get_children():
		_contenedor_aceras.remove_child(h)
		h.queue_free()
	if not datos is Array:
		return
	for d in datos:
		if d is Dictionary:
			var nodo_c: Node3D = null
			if str(d.get("tipo", "")) == "cruce":
				nodo_c = _construir_aceras_cruce(d)
			else:
				nodo_c = _construir_acera_final(d)
			if nodo_c != null:
				_aceras_finalizadas.append(d.duplicate(true))
