class_name ControladorObjetos
extends Node3D

const GeneradorModelosCiudad = preload("res://mundo/editor_mapas/GeneradorModelosCiudad.gd")

## ControladorObjetos.gd — Gestor de colocación, rotación, ajuste de cuadrícula y demolición
## de edificios, árboles y mobiliario urbano estilo Cities: Skylines.

signal objeto_colocado(objeto: Node3D)
signal objeto_demolido(posicion: Vector3)
signal lista_objetos_actualizada(cantidad: int)
signal objeto_seleccionado_cambiado(hay_seleccion: bool, datos: Dictionary)

@export var snap_cuadricula_activo: bool = false
@export var snap_carretera_activo: bool = true
@export var tamano_cuadricula: float = 4.0
@export var rotacion_actual_grados: float = 0.0
var controlador_carreteras = null

var id_objeto_seleccionado: String = "casa_suburbana"
var config_casa_modular_actual: Dictionary = DatosCasaModular.crear_config_defecto()
var modo_demolicion: bool = false
var modo_auto_casas: bool = false
var radio_auto_casas: float = 35.0
var objeto_seleccionado: Node3D = null
var preview_pendiente_activa: bool = false
var pos_preview_pendiente: Vector3 = Vector3.ZERO
var preview_superpuesta: bool = false
var _preview_tint_rojo: bool = false
var modo_mover_objeto_libre: bool = false
var _grupo_botones_preview_3d: Node3D = null
var _grupo_botones_seleccion_3d: Node3D = null
var _botones_3d_refs: Dictionary = {}

var _contenedor_objetos: Node3D
var _preview_fantasma: Node3D
var _marcador_demolicion: MeshInstance3D = null
var _caja_delimitadora: Node3D = null
var _mesh_caja_solida: MeshInstance3D = null
var _mesh_caja_lineas: MeshInstance3D = null
var _flechas_gizmo: Array[Dictionary] = [] # {"nodo": Node3D, "eje_local": Vector3, "mat": StandardMaterial3D}
var _objetos_en_escena: Array[Node3D] = []
var _objeto_resaltado_demolicion: Node3D = null
var _preview_anillo_dispersion: MeshInstance3D = null
var _mat_anillo_dispersion: StandardMaterial3D = null

# ── PINCEL DISPERSOR DE VEGETACIÓN (MULTIMESH SCATTER BRUSH) ─────────
var modo_pincel_dispersion: bool = false
var modo_zona_roja_arboleda: bool = false
var radio_pincel_dispersion: float = 14.0
var densidad_pincel_dispersion: int = 4
var controlador_terreno: Node = null
var _contenedor_multimesh: Node3D = null
var _contenedor_zonas_rojas: Node3D = null
var _zonas_rojas_arboleda: Array[Dictionary] = [] # {"pos": Vector3, "radio": float, "nodo": MeshInstance3D}
var _mat_zona_roja: StandardMaterial3D = null
var _mat_zona_roja_borde: StandardMaterial3D = null
var _multimeshes_por_modelo: Dictionary = {} # id_modelo -> MultiMeshInstance3D
var _transforms_por_modelo: Dictionary = {}  # id_modelo -> Array[Transform3D]
var _base_transforms_por_modelo: Dictionary = {} # id_modelo -> Transform3D

func _ready() -> void:
	_contenedor_objetos = Node3D.new()
	_contenedor_objetos.name = "ContenedorObjetos_Editor"
	add_child(_contenedor_objetos)
	
	_contenedor_multimesh = Node3D.new()
	_contenedor_multimesh.name = "ContenedorMultiMesh_Vegetacion"
	add_child(_contenedor_multimesh)
	
	_contenedor_zonas_rojas = Node3D.new()
	_contenedor_zonas_rojas.name = "ContenedorZonasRojas_Arboleda"
	add_child(_contenedor_zonas_rojas)
	
	_crear_preview_fantasma()
	_crear_marcador_demolicion()
	_crear_anillo_dispersion()
	_crear_nodo_caja_delimitadora()

func _crear_anillo_dispersion() -> void:
	_preview_anillo_dispersion = MeshInstance3D.new()
	_preview_anillo_dispersion.name = "PreviewAnilloDispersion"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	_preview_anillo_dispersion.mesh = torus
	_mat_anillo_dispersion = StandardMaterial3D.new()
	_mat_anillo_dispersion.albedo_color = Color(0.88, 0.68, 0.28, 0.85)
	_mat_anillo_dispersion.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_anillo_dispersion.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_anillo_dispersion.material_override = _mat_anillo_dispersion
	_preview_anillo_dispersion.scale = Vector3(radio_pincel_dispersion, 1.0, radio_pincel_dispersion)
	_preview_anillo_dispersion.visible = false
	add_child(_preview_anillo_dispersion)

func _crear_marcador_demolicion() -> void:
	_marcador_demolicion = MeshInstance3D.new()
	_marcador_demolicion.name = "MarcadorDemolicion"
	var torus := TorusMesh.new()
	torus.inner_radius = 3.6
	torus.outer_radius = 4.0
	torus.rings = 36
	torus.ring_segments = 6
	_marcador_demolicion.mesh = torus
	
	var mat_demo := StandardMaterial3D.new()
	mat_demo.albedo_color = Color(0.78, 0.28, 0.26, 0.85) # Technical Crimson
	mat_demo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_demo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marcador_demolicion.material_override = mat_demo
	_marcador_demolicion.visible = false
	add_child(_marcador_demolicion)

func seleccionar_objeto(id_modelo: String) -> void:
	if id_modelo in ["", "rotar", "snap", "grid", "dispersion", "borrar", "catalogo", "demoler", "mover", "res", "com", "inst", "hist", "ind", "zonas", "auto_casas", "zonificar"]:
		return
	modo_demolicion = false
	id_objeto_seleccionado = id_modelo
	_recrear_preview_fantasma()

func establecer_config_casa_modular(cfg: Dictionary) -> void:
	config_casa_modular_actual = DatosCasaModular.normalizar_config(cfg)
	modo_demolicion = false
	id_objeto_seleccionado = "casa_modular"
	_recrear_preview_fantasma()

func aplicar_config_a_casa_seleccionada(cfg: Dictionary) -> bool:
	if objeto_seleccionado and is_instance_valid(objeto_seleccionado) and objeto_seleccionado.get_meta("es_casa_modular", false):
		GeneradorCasaModular.reconstruir_casa(objeto_seleccionado, cfg)
		_agregar_base_concreto_casa(objeto_seleccionado)
		_actualizar_caja_delimitadora(_calcular_aabb_objeto(objeto_seleccionado))
		return true
	return false

func _instanciar_modelo_actual() -> Node3D:
	if id_objeto_seleccionado == "casa_modular":
		return GeneradorCasaModular.crear_casa(config_casa_modular_actual)
	return GeneradorModelosCiudad.crear_instancia_objeto(id_objeto_seleccionado)

func alternar_demolicion() -> void:
	modo_demolicion = not modo_demolicion
	if modo_demolicion:
		if _preview_fantasma:
			_preview_fantasma.visible = false
	else:
		if _preview_fantasma:
			_preview_fantasma.visible = true

func rotar_objeto(paso_grados: float = 45.0) -> void:
	rotacion_actual_grados = fmod(rotacion_actual_grados + paso_grados, 360.0)
	if is_instance_valid(objeto_seleccionado):
		rotar_objeto_seleccionado(paso_grados)
	elif _preview_fantasma:
		_preview_fantasma.rotation_degrees.y = rotacion_actual_grados

func alternar_snap_cuadricula() -> bool:
	snap_cuadricula_activo = not snap_cuadricula_activo
	return snap_cuadricula_activo

func calcular_posicion_snap(pos_mundo: Vector3) -> Vector3:
	return calcular_transform_snap(pos_mundo)["pos"]

func calcular_transform_snap(pos_mundo: Vector3) -> Dictionary:
	var res := pos_mundo
	var rot_y := rotacion_actual_grados
	var snapped_via := false
	if snap_carretera_activo and controlador_carreteras and controlador_carreteras.get("road_container") and is_instance_valid(controlador_carreteras.road_container):
		var rc = controlador_carreteras.road_container
		var mejor_d := 16.0
		var mejor_pos := Vector3.ZERO
		var mejor_tan := Vector3.FORWARD
		var mejor_ancho := 8.8
		for seg_obj in rc.get_segments():
			var seg := seg_obj as Node3D
			if not is_instance_valid(seg):
				continue
			var curve := seg.get("curve") as Curve3D
			if not curve:
				continue
			var loc := seg.to_local(pos_mundo) if seg.is_inside_tree() else (pos_mundo - seg.position)
			var off: float = curve.get_closest_offset(loc)
			var pt_loc: Vector3 = curve.sample_baked(off)
			var pt_w: Vector3 = seg.to_global(pt_loc) if seg.is_inside_tree() else (seg.position + pt_loc)
			var d := Vector2(pos_mundo.x - pt_w.x, pos_mundo.z - pt_w.z).length()
			if d < mejor_d:
				mejor_d = d
				mejor_pos = pt_w
				var eps := clampf(off + 0.5, 0.0, curve.get_baked_length())
				var pt2_loc: Vector3 = curve.sample_baked(eps)
				var pt2_w: Vector3 = seg.to_global(pt2_loc) if seg.is_inside_tree() else (seg.position + pt2_loc)
				var t_dir: Vector3 = pt2_w - pt_w
				t_dir.y = 0.0
				if t_dir.length_squared() < 0.001 and off > 0.5:
					var pt0_loc: Vector3 = curve.sample_baked(off - 0.5)
					var pt0_w: Vector3 = seg.to_global(pt0_loc) if seg.is_inside_tree() else (seg.position + pt0_loc)
					t_dir = pt_w - pt0_w
					t_dir.y = 0.0
				mejor_tan = t_dir.normalized() if t_dir.length_squared() > 0.0001 else Vector3.FORWARD
				var sp = seg.get("start_point")
				if controlador_carreteras.has_method("_obtener_ancho_via_punto") and sp != null and is_instance_valid(sp):
					mejor_ancho = float(controlador_carreteras._obtener_ancho_via_punto(sp))
				snapped_via = true
		if snapped_via:
			var lado := Vector2(pos_mundo.x - mejor_pos.x, pos_mundo.z - mejor_pos.z)
			var lat_r := Vector3(-mejor_tan.z, 0.0, mejor_tan.x)
			var signo := 1.0 if lado.dot(Vector2(lat_r.x, lat_r.z)) >= 0.0 else -1.0
			var min_retiro := 6.5
			if is_instance_valid(_preview_fantasma):
				var aabb_p := _calcular_aabb_objeto(_preview_fantasma)
				min_retiro = maxf(6.5, aabb_p.size.z * 0.55 + 2.8)
			var dist_borde := maxf(mejor_ancho * 0.5 + min_retiro, minf(mejor_d, mejor_ancho * 0.5 + min_retiro + 3.5))
			res = Vector3(mejor_pos.x + lat_r.x * signo * dist_borde, pos_mundo.y, mejor_pos.z + lat_r.z * signo * dist_borde)
			if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
				res.y = float(controlador_terreno.obtener_altura(res))
			var dir_hacia_via := -lat_r * signo
			rot_y = rad_to_deg(atan2(dir_hacia_via.x, dir_hacia_via.z))
			return {"pos": res, "rot_y": rot_y, "snapped_via": true}
	if snap_cuadricula_activo:
		res.x = round(pos_mundo.x / tamano_cuadricula) * tamano_cuadricula
		res.z = round(pos_mundo.z / tamano_cuadricula) * tamano_cuadricula
	return {"pos": res, "rot_y": rot_y, "snapped_via": false}

func _crear_nodo_caja_delimitadora() -> void:
	_caja_delimitadora = Node3D.new()
	_caja_delimitadora.name = "CajaDelimitadora_Editor"
	_caja_delimitadora.visible = false
	
	_mesh_caja_lineas = MeshInstance3D.new()
	_mesh_caja_lineas.name = "CajaLineas"
	var mat_lineas := StandardMaterial3D.new()
	mat_lineas.albedo_color = Color(0.95, 0.78, 0.35, 0.95) # Amber brillante bordes
	mat_lineas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh_caja_lineas.material_override = mat_lineas
	_caja_delimitadora.add_child(_mesh_caja_lineas)
	
	_crear_flechas_gizmo()
	add_child(_caja_delimitadora)

func _crear_flechas_gizmo() -> void:
	_flechas_gizmo.clear()
	var definiciones := [
		{"nombre": "FlechaPosX", "eje": Vector3(1, 0, 0), "color": Color(0.95, 0.34, 0.28, 1.0)},
		{"nombre": "FlechaNegX", "eje": Vector3(-1, 0, 0), "color": Color(0.95, 0.34, 0.28, 1.0)},
		{"nombre": "FlechaPosY", "eje": Vector3(0, 1, 0), "color": Color(0.32, 0.88, 0.42, 1.0)},
		{"nombre": "FlechaNegY", "eje": Vector3(0, -1, 0), "color": Color(0.32, 0.88, 0.42, 1.0)},
		{"nombre": "FlechaPosZ", "eje": Vector3(0, 0, 1), "color": Color(0.28, 0.74, 0.98, 1.0)},
		{"nombre": "FlechaNegZ", "eje": Vector3(0, 0, -1), "color": Color(0.28, 0.74, 0.98, 1.0)}
	]
	for def in definiciones:
		var nodo_f := Node3D.new()
		nodo_f.name = def["nombre"]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = def["color"]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.render_priority = 4

		# Asta de la flecha (eje +Y local, luego rotada hacia def["eje"])
		var mi_asta := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.22
		cyl.bottom_radius = 0.22
		cyl.height = 2.4
		mi_asta.mesh = cyl
		mi_asta.position = Vector3(0, 1.2, 0)
		mi_asta.material_override = mat
		nodo_f.add_child(mi_asta)

		# Punta cónica de la flecha
		var mi_punta := MeshInstance3D.new()
		var cono := CylinderMesh.new()
		cono.top_radius = 0.0
		cono.bottom_radius = 0.62
		cono.height = 1.25
		mi_punta.mesh = cono
		mi_punta.position = Vector3(0, 2.85, 0)
		mi_punta.material_override = mat
		nodo_f.add_child(mi_punta)

		# Orientar +Y hacia la dirección del eje
		var eje: Vector3 = def["eje"]
		if eje.is_equal_approx(Vector3(1, 0, 0)):
			nodo_f.rotation_degrees = Vector3(0, 0, -90)
		elif eje.is_equal_approx(Vector3(-1, 0, 0)):
			nodo_f.rotation_degrees = Vector3(0, 0, 90)
		elif eje.is_equal_approx(Vector3(0, -1, 0)):
			nodo_f.rotation_degrees = Vector3(180, 0, 0)
		elif eje.is_equal_approx(Vector3(0, 0, 1)):
			nodo_f.rotation_degrees = Vector3(90, 0, 0)
		elif eje.is_equal_approx(Vector3(0, 0, -1)):
			nodo_f.rotation_degrees = Vector3(-90, 0, 0)

		_caja_delimitadora.add_child(nodo_f)
		_flechas_gizmo.append({"nodo": nodo_f, "eje_local": eje, "mat": mat})

func _calcular_aabb_objeto(obj: Node3D) -> AABB:
	var aabb_total := AABB()
	var primera := true
	for hijo in obj.find_children("*", "MeshInstance3D"):
		var mi := hijo as MeshInstance3D
		if mi and mi.mesh:
			var mesh_aabb = mi.mesh.get_aabb()
			var xf = obj.global_transform.affine_inverse() * mi.global_transform
			var aabb_trans = xf * mesh_aabb
			if primera:
				aabb_total = aabb_trans
				primera = false
			else:
				aabb_total = aabb_total.merge(aabb_trans)
	if primera:
		aabb_total = AABB(Vector3(-2.0, 0.0, -2.0), Vector3(4.0, 3.5, 4.0))
	return aabb_total

func _actualizar_caja_delimitadora(aabb: AABB) -> void:
	if not _caja_delimitadora or not is_instance_valid(objeto_seleccionado):
		return
	
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	
	var margen := 0.45
	var x0 = aabb.position.x - margen
	var x1 = aabb.end.x + margen
	var z0 = aabb.position.z - margen
	var z1 = aabb.end.z + margen
	var y_base = minf(aabb.position.y, 0.0) + 0.12
	var y_top = maxf(aabb.end.y, 2.5) + 0.35
	
	var p0 = Vector3(x0, y_base, z0)
	var p1 = Vector3(x1, y_base, z0)
	var p2 = Vector3(x1, y_base, z1)
	var p3 = Vector3(x0, y_base, z1)
	
	var t0 = Vector3(x0, y_top, z0)
	var t1 = Vector3(x1, y_top, z0)
	var t2 = Vector3(x1, y_top, z1)
	var t3 = Vector3(x0, y_top, z1)
	
	# Base inferior
	im.surface_add_vertex(p0); im.surface_add_vertex(p1)
	im.surface_add_vertex(p1); im.surface_add_vertex(p2)
	im.surface_add_vertex(p2); im.surface_add_vertex(p3)
	im.surface_add_vertex(p3); im.surface_add_vertex(p0)
	
	# Tapa superior
	im.surface_add_vertex(t0); im.surface_add_vertex(t1)
	im.surface_add_vertex(t1); im.surface_add_vertex(t2)
	im.surface_add_vertex(t2); im.surface_add_vertex(t3)
	im.surface_add_vertex(t3); im.surface_add_vertex(t0)
	
	# 4 Aristas verticales completas de la caja delimitadora
	im.surface_add_vertex(p0); im.surface_add_vertex(t0)
	im.surface_add_vertex(p1); im.surface_add_vertex(t1)
	im.surface_add_vertex(p2); im.surface_add_vertex(t2)
	im.surface_add_vertex(p3); im.surface_add_vertex(t3)
	
	im.surface_end()
	_mesh_caja_lineas.mesh = im
	_mesh_caja_lineas.position = Vector3.ZERO
	
	_caja_delimitadora.global_position = objeto_seleccionado.global_position
	_caja_delimitadora.rotation_degrees.y = objeto_seleccionado.rotation_degrees.y
	_caja_delimitadora.visible = true

	# Posicionar las 4 flechas justo por el borde exterior de la caja delimitadora
	var y_flecha: float = clampf(aabb.size.y * 0.25, 0.85, 2.2)
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (z0 + z1) * 0.5
	var sep_borde: float = 0.45
	for f in _flechas_gizmo:
		var nodo_f: Node3D = f["nodo"]
		var eje: Vector3 = f["eje_local"]
		if eje.x > 0.5:
			nodo_f.position = Vector3(x1 + sep_borde, y_flecha, cz)
		elif eje.x < -0.5:
			nodo_f.position = Vector3(x0 - sep_borde, y_flecha, cz)
		elif eje.y > 0.5:
			nodo_f.position = Vector3(cx, aabb.end.y + margen + sep_borde, cz)
		elif eje.y < -0.5:
			nodo_f.position = Vector3(cx, aabb.position.y - margen - sep_borde, cz)
		elif eje.z > 0.5:
			nodo_f.position = Vector3(cx, y_flecha, z1 + sep_borde)
		elif eje.z < -0.5:
			nodo_f.position = Vector3(cx, y_flecha, z0 - sep_borde)

func detectar_flecha_gizmo_por_rayo(ray_origen: Vector3, ray_dir: Vector3) -> Vector3:
	if not _caja_delimitadora or not _caja_delimitadora.visible or not is_instance_valid(objeto_seleccionado):
		return Vector3.ZERO
	var mejor_eje := Vector3.ZERO
	var menor_dist_cam: float = INF
	for f in _flechas_gizmo:
		var nodo_f: Node3D = f["nodo"]
		var eje_local: Vector3 = f["eje_local"]
		var eje_mundo := (_caja_delimitadora.global_transform.basis * eje_local).normalized()
		var centro_flecha := nodo_f.global_position + eje_mundo * 1.5
		var aabb_f := AABB(centro_flecha - Vector3(1.8, 1.8, 1.8), Vector3(3.6, 3.6, 3.6))
		var hit = aabb_f.intersects_ray(ray_origen, ray_dir)
		if hit != null:
			var d_cam := ray_origen.distance_squared_to(hit)
			if d_cam < menor_dist_cam:
				menor_dist_cam = d_cam
				mejor_eje = eje_mundo
	return mejor_eje

func mover_objeto_en_eje(obj: Node3D, pos_origen: Vector3, eje_mundo: Vector3, pos_terreno: Vector3) -> void:
	if not is_instance_valid(obj):
		return
	if absf(eje_mundo.y) > 0.5:
		var nueva_y: float = pos_terreno.y
		var pos_f := Vector3(pos_origen.x, nueva_y, pos_origen.z)
		obj.global_position = pos_f
		if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
			var h_terr: float = controlador_terreno.obtener_altura(pos_f)
			obj.set_meta("offset_y", nueva_y - h_terr)
		if obj == objeto_seleccionado and _caja_delimitadora:
			_caja_delimitadora.global_position = pos_f
		return
	var eje_xz := Vector3(eje_mundo.x, 0.0, eje_mundo.z).normalized()
	if eje_xz.length_squared() < 0.001:
		return
	var delta_xz := Vector3(pos_terreno.x - pos_origen.x, 0.0, pos_terreno.z - pos_origen.z)
	var proyeccion: float = delta_xz.dot(eje_xz)
	var pos_objetivo := pos_origen + eje_xz * proyeccion
	mover_objeto(obj, pos_objetivo)

func seleccionar_objeto_en_escena(obj: Node3D) -> Dictionary:
	if not is_instance_valid(obj):
		deseleccionar_objeto()
		return {}
		
	objeto_seleccionado = obj
	modo_mover_objeto_libre = false
	limpiar_preview_pendiente()
	rotacion_actual_grados = obj.rotation_degrees.y
	if _preview_fantasma:
		_preview_fantasma.visible = false
		
	var aabb = _calcular_aabb_objeto(obj)
	_actualizar_caja_delimitadora(aabb)
	establecer_visibilidad_gizmo_flechas(false)
	_asegurar_botones_3d_ciudad()
	if is_instance_valid(_grupo_botones_seleccion_3d):
		_grupo_botones_seleccion_3d.visible = true
		var h_top := maxf(aabb.end.y, 4.5) + 3.8
		_grupo_botones_seleccion_3d.global_position = obj.global_position + Vector3(0.0, h_top, 0.0)
	
	var datos = obtener_datos_objeto_seleccionado()
	objeto_seleccionado_cambiado.emit(true, datos)
	return datos

func deseleccionar_objeto() -> void:
	objeto_seleccionado = null
	modo_mover_objeto_libre = false
	establecer_visibilidad_gizmo_flechas(false)
	if _caja_delimitadora:
		_caja_delimitadora.visible = false
	if is_instance_valid(_grupo_botones_seleccion_3d):
		_grupo_botones_seleccion_3d.visible = false
	objeto_seleccionado_cambiado.emit(false, {})

func establecer_visibilidad_gizmo_flechas(mostrar: bool) -> void:
	for f in _flechas_gizmo:
		var nodo_f: Node3D = f.get("nodo")
		if is_instance_valid(nodo_f):
			nodo_f.visible = mostrar

func obtener_datos_objeto_seleccionado() -> Dictionary:
	if not is_instance_valid(objeto_seleccionado):
		return {}
	var id_mod = objeto_seleccionado.get_meta("id_modelo", id_objeto_seleccionado)
	return {
		"id": id_mod,
		"nombre": id_mod.replace("_", " ").capitalize(),
		"posicion": objeto_seleccionado.global_position,
		"rotacion_y": objeto_seleccionado.rotation_degrees.y,
		"rotacion_z": objeto_seleccionado.rotation_degrees.z,
		"offset_y": float(objeto_seleccionado.get_meta("offset_y", 0.0))
	}

func rotar_objeto_seleccionado(delta_grados: float) -> float:
	if not is_instance_valid(objeto_seleccionado):
		return 0.0
	var nuevo_ang = fmod(objeto_seleccionado.rotation_degrees.y + delta_grados, 360.0)
	if nuevo_ang < 0.0:
		nuevo_ang += 360.0
	objeto_seleccionado.rotation_degrees.y = nuevo_ang
	rotacion_actual_grados = nuevo_ang
	if _caja_delimitadora:
		_caja_delimitadora.rotation_degrees.y = nuevo_ang
	return nuevo_ang

func establecer_rotacion_objeto_seleccionado(grados: float) -> float:
	if not is_instance_valid(objeto_seleccionado):
		return 0.0
	var ang = fmod(grados, 360.0)
	if ang < 0.0:
		ang += 360.0
	objeto_seleccionado.rotation_degrees.y = ang
	rotacion_actual_grados = ang
	if _caja_delimitadora:
		_caja_delimitadora.rotation_degrees.y = ang
	return ang

func establecer_inclinacion_objeto_seleccionado(grados: float) -> float:
	if not is_instance_valid(objeto_seleccionado):
		return 0.0
	var ang := clampf(grados, -90.0, 90.0)
	objeto_seleccionado.rotation_degrees.z = ang
	return ang

func modificar_altura_objeto_seleccionado(delta_y: float) -> float:
	if not is_instance_valid(objeto_seleccionado):
		return 0.0
	var off_actual = float(objeto_seleccionado.get_meta("offset_y", 0.0))
	off_actual = clamp(off_actual + delta_y, -10.0, 50.0)
	objeto_seleccionado.set_meta("offset_y", off_actual)
	objeto_seleccionado.global_position.y += delta_y
	if _caja_delimitadora:
		_caja_delimitadora.global_position.y = objeto_seleccionado.global_position.y
	return off_actual

func establecer_altura_offset_seleccionado(nuevo_offset: float) -> float:
	if not is_instance_valid(objeto_seleccionado):
		return 0.0
	var off_prev = float(objeto_seleccionado.get_meta("offset_y", 0.0))
	var delta = nuevo_offset - off_prev
	return modificar_altura_objeto_seleccionado(delta)

func reemplazar_objeto_seleccionado(nuevo_id: String = "") -> Node3D:
	if not is_instance_valid(objeto_seleccionado):
		return null
	var obj_viejo = objeto_seleccionado
	var id_reemplazo = nuevo_id if not nuevo_id.is_empty() else id_objeto_seleccionado
	var pos = obj_viejo.global_position
	var rot_y = obj_viejo.rotation_degrees.y
	var off_y = float(obj_viejo.get_meta("offset_y", 0.0))
	
	_objetos_en_escena.erase(obj_viejo)
	obj_viejo.queue_free()
	
	var nuevo_obj = GeneradorModelosCiudad.crear_instancia_objeto(id_reemplazo)
	_contenedor_objetos.add_child(nuevo_obj)
	nuevo_obj.global_position = pos
	nuevo_obj.rotation_degrees.y = rot_y
	nuevo_obj.set_meta("offset_y", off_y)
	nuevo_obj.set_meta("es_objeto_ciudad", true)
	_objetos_en_escena.append(nuevo_obj)
	
	seleccionar_objeto_en_escena(nuevo_obj)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return nuevo_obj

func eliminar_objeto_seleccionado() -> bool:
	if not is_instance_valid(objeto_seleccionado):
		return false
	var obj = objeto_seleccionado
	var pos = obj.global_position
	deseleccionar_objeto()
	_objetos_en_escena.erase(obj)
	obj.queue_free()
	objeto_demolido.emit(pos)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return true

func mover_objeto(obj: Node3D, pos_mundo: Vector3) -> void:
	if not is_instance_valid(obj):
		return
	var pos_final = calcular_posicion_snap(pos_mundo)
	if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
		pos_final.y = controlador_terreno.obtener_altura(pos_final)
	var off_y = float(obj.get_meta("offset_y", 0.0))
	pos_final.y += off_y
	obj.global_position = pos_final
	if obj == objeto_seleccionado and _caja_delimitadora:
		_caja_delimitadora.global_position = pos_final

func actualizar_cursor_objeto(pos_mundo: Vector3, visible_en_pantalla: bool) -> void:
	if is_instance_valid(objeto_seleccionado):
		if _preview_fantasma:
			_preview_fantasma.visible = false
		if _preview_anillo_dispersion:
			_preview_anillo_dispersion.visible = false
		if _marcador_demolicion:
			_marcador_demolicion.visible = false
		return
		
	if modo_demolicion:
		if _preview_fantasma:
			_preview_fantasma.visible = false
		if _preview_anillo_dispersion:
			_preview_anillo_dispersion.visible = false
		if _marcador_demolicion:
			_marcador_demolicion.visible = visible_en_pantalla
			if visible_en_pantalla:
				_marcador_demolicion.global_position = pos_mundo + Vector3(0, 0.15, 0)
		return
		
	if _marcador_demolicion:
		_marcador_demolicion.visible = false

	if _preview_anillo_dispersion:
		_preview_anillo_dispersion.visible = visible_en_pantalla and (modo_pincel_dispersion or modo_auto_casas or modo_zona_roja_arboleda)
		if _preview_anillo_dispersion.visible:
			_preview_anillo_dispersion.global_position = pos_mundo + Vector3(0, 0.25, 0)
			var r_anillo := radio_auto_casas if modo_auto_casas else radio_pincel_dispersion
			_preview_anillo_dispersion.scale = Vector3(r_anillo, 1.0, r_anillo)
			if _mat_anillo_dispersion:
				_mat_anillo_dispersion.albedo_color = Color(0.95, 0.22, 0.20, 0.92) if modo_zona_roja_arboleda else Color(0.88, 0.68, 0.28, 0.85)
		
	if not _preview_fantasma:
		return
		
	_preview_fantasma.visible = (visible_en_pantalla or preview_pendiente_activa) and (not modo_auto_casas) and (not modo_zona_roja_arboleda)
	if _preview_fantasma.visible:
		var pos_ref := pos_preview_pendiente if preview_pendiente_activa else pos_mundo
		var xf_snap := calcular_transform_snap(pos_ref)
		_preview_fantasma.global_position = xf_snap["pos"]
		_preview_fantasma.rotation_degrees.y = float(xf_snap["rot_y"])
		preview_superpuesta = hay_superposicion_en_posicion(xf_snap["pos"], _preview_fantasma)
		_aplicar_color_preview_fantasma(preview_superpuesta)
		if preview_pendiente_activa and is_instance_valid(_grupo_botones_preview_3d):
			_grupo_botones_preview_3d.visible = true
			var aabb_p := _calcular_aabb_objeto(_preview_fantasma)
			var h_p := maxf(aabb_p.end.y, 4.5) + 3.8
			_grupo_botones_preview_3d.global_position = Vector3(xf_snap["pos"].x, xf_snap["pos"].y + h_p, xf_snap["pos"].z)
			var s_ok: Sprite3D = _botones_3d_refs.get("aceptar")
			if is_instance_valid(s_ok):
				s_ok.visible = not preview_superpuesta
	elif is_instance_valid(_grupo_botones_preview_3d):
		_grupo_botones_preview_3d.visible = false

func _aplicar_color_preview_fantasma(superpuesto: bool) -> void:
	if superpuesto == _preview_tint_rojo or not is_instance_valid(_preview_fantasma):
		return
	_preview_tint_rojo = superpuesto
	var col_target := Color(0.95, 0.20, 0.18, 0.72) if superpuesto else Color(0.88, 0.68, 0.28, 0.65)
	for hijo in _preview_fantasma.find_children("*", "MeshInstance3D"):
		var mi := hijo as MeshInstance3D
		if not mi or not mi.mesh:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(s) as StandardMaterial3D
			if mat:
				mat.albedo_color = col_target

func _obbs_2d_se_superponen(pos_a: Vector3, rot_a_deg: float, aabb_a: AABB, pos_b: Vector3, rot_b_deg: float, aabb_b: AABB, margen: float = 0.15) -> bool:
	var c_a := Vector2(pos_a.x, pos_a.z)
	var c_b := Vector2(pos_b.x, pos_b.z)
	var ang_a := deg_to_rad(-rot_a_deg)
	var ang_b := deg_to_rad(-rot_b_deg)
	var ax_a := Vector2(cos(ang_a), sin(ang_a))
	var az_a := Vector2(-sin(ang_a), cos(ang_a))
	var ax_b := Vector2(cos(ang_b), sin(ang_b))
	var az_b := Vector2(-sin(ang_b), cos(ang_b))

	var min_ax := aabb_a.position.x - margen
	var max_ax := aabb_a.end.x + margen
	var min_az := aabb_a.position.z - margen
	var max_az := aabb_a.end.z + margen

	var min_bx := aabb_b.position.x
	var max_bx := aabb_b.end.x
	var min_bz := aabb_b.position.z
	var max_bz := aabb_b.end.z

	var corners_a: Array[Vector2] = [
		c_a + ax_a * min_ax + az_a * min_az,
		c_a + ax_a * max_ax + az_a * min_az,
		c_a + ax_a * max_ax + az_a * max_az,
		c_a + ax_a * min_ax + az_a * max_az
	]
	var corners_b: Array[Vector2] = [
		c_b + ax_b * min_bx + az_b * min_bz,
		c_b + ax_b * max_bx + az_b * min_bz,
		c_b + ax_b * max_bx + az_b * max_bz,
		c_b + ax_b * min_bx + az_b * max_bz
	]
	for axis: Vector2 in [ax_a, az_a, ax_b, az_b]:
		var pa_min := INF
		var pa_max := -INF
		for p: Vector2 in corners_a:
			var proj: float = p.dot(axis)
			pa_min = minf(pa_min, proj)
			pa_max = maxf(pa_max, proj)
		var pb_min := INF
		var pb_max := -INF
		for p: Vector2 in corners_b:
			var proj: float = p.dot(axis)
			pb_min = minf(pb_min, proj)
			pb_max = maxf(pb_max, proj)
		if pa_max <= pb_min or pb_max <= pa_min:
			return false
	return true

func hay_superposicion_en_posicion(pos_mundo: Vector3, nodo_ref: Node3D = null, ignorar_obj: Node3D = null) -> bool:
	var aabb_ref := AABB(Vector3(-4.0, 0.0, -4.0), Vector3(8.0, 5.0, 8.0))
	var rot_ref := rotacion_actual_grados
	if is_instance_valid(nodo_ref):
		aabb_ref = _calcular_aabb_objeto(nodo_ref)
		rot_ref = nodo_ref.rotation_degrees.y
	var radio_ref := maxf(maxf(aabb_ref.size.x, aabb_ref.size.z) * 0.5, 2.2)

	# 1. Verificar contra objetos ya colocados en escena con SAT 2D exacto
	for obj in _objetos_en_escena:
		if not is_instance_valid(obj) or obj == ignorar_obj:
			continue
		var aabb_obj := _calcular_aabb_objeto(obj)
		if _obbs_2d_se_superponen(pos_mundo, rot_ref, aabb_ref, obj.global_position, obj.rotation_degrees.y, aabb_obj, 0.2):
			return true

	# 2. Verificar contra carreteras existentes
	if controlador_carreteras and is_instance_valid(controlador_carreteras) and controlador_carreteras.road_container and is_instance_valid(controlador_carreteras.road_container):
		for seg in controlador_carreteras.road_container.get_segments():
			if not is_instance_valid(seg) or not seg.curve:
				continue
			var ancho_via := 9.0
			if seg.start_point and is_instance_valid(seg.start_point):
				ancho_via = maxf(ancho_via, float(seg.start_point.lane_width) * float(maxi(seg.start_point.lanes.size(), 2)))
			var margen_via := ancho_via * 0.5 + radio_ref * 0.92
			var curve: Curve3D = seg.curve
			var largo := curve.get_baked_length()
			var pasos := maxi(int(ceil(largo / 5.0)), 3)
			for i in range(pasos + 1):
				var t_l := largo * (float(i) / float(pasos))
				var p_seg: Vector3 = seg.to_global(curve.sample_baked(t_l))
				if Vector2(pos_mundo.x - p_seg.x, pos_mundo.z - p_seg.z).length() < margen_via:
					return true

	# 3. Verificar contra otros colisionadores 3D (muros, parqueos, gasolineras, etc.), ignorando terreno
	if is_inside_tree() and get_world_3d() and get_world_3d().direct_space_state:
		var q := PhysicsShapeQueryParameters3D.new()
		var shp := BoxShape3D.new()
		shp.size = Vector3(maxf(aabb_ref.size.x, 3.0), 8.0, maxf(aabb_ref.size.z, 3.0))
		q.shape = shp
		q.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(rot_ref)), pos_mundo + Vector3(0.0, 4.2, 0.0))
		q.collide_with_bodies = true
		q.collide_with_areas = false
		var hits := get_world_3d().direct_space_state.intersect_shape(q, 12)
		for h in hits:
			var col_n = h.get("collider")
			if not is_instance_valid(col_n):
				continue
			if ignorar_obj and (col_n == ignorar_obj or ignorar_obj.is_ancestor_of(col_n)):
				continue
			var nom_c := str(col_n.name).to_lower()
			if "terrain" in nom_c or "suelo" in nom_c or "ground" in nom_c or "piso" in nom_c:
				continue
			if col_n is Terrain3D:
				continue
			return true

	return false

func _cargar_icono_3d_obj(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		var t := load(ruta) as Texture2D
		if t:
			return t
	if FileAccess.file_exists(ruta):
		var img := Image.new()
		if img.load_svg_from_file(ruta) == OK:
			return ImageTexture.create_from_image(img)
	return null

func _crear_sprite_boton_3d(nombre: String, ruta_svg: String) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.name = nombre
	spr.texture = _cargar_icono_3d_obj(ruta_svg)
	spr.fixed_size = true
	spr.pixel_size = 0.00145
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.no_depth_test = true
	spr.double_sided = true
	spr.transparent = true
	spr.render_priority = 127
	spr.sorting_offset = 100.0
	return spr

func _asegurar_botones_3d_ciudad() -> void:
	if not is_instance_valid(_grupo_botones_preview_3d):
		_grupo_botones_preview_3d = Node3D.new()
		_grupo_botones_preview_3d.name = "BotonesPreviewCiudad3D"
		_grupo_botones_preview_3d.visible = false
		add_child(_grupo_botones_preview_3d)
		var spr_ok := _crear_sprite_boton_3d("BtnAceptar3D", "res://recursos/iconos_editor/btn_aceptar_3d.svg")
		var spr_no := _crear_sprite_boton_3d("BtnCancelar3D", "res://recursos/iconos_editor/btn_cancelar_3d.svg")
		_grupo_botones_preview_3d.add_child(spr_ok)
		_grupo_botones_preview_3d.add_child(spr_no)
		_botones_3d_refs["aceptar"] = spr_ok
		_botones_3d_refs["cancelar"] = spr_no

	if not is_instance_valid(_grupo_botones_seleccion_3d):
		_grupo_botones_seleccion_3d = Node3D.new()
		_grupo_botones_seleccion_3d.name = "BotonesSeleccionCiudad3D"
		_grupo_botones_seleccion_3d.visible = false
		add_child(_grupo_botones_seleccion_3d)
		var spr_rep := _crear_sprite_boton_3d("BtnReemplazar3D", "res://recursos/iconos_editor/btn_reemplazar_3d.svg")
		var spr_dem := _crear_sprite_boton_3d("BtnDemoler3D", "res://recursos/iconos_editor/btn_demoler_icono_3d.svg")
		var spr_mov := _crear_sprite_boton_3d("BtnMover3D", "res://recursos/iconos_editor/btn_mover_3d.svg")
		_grupo_botones_seleccion_3d.add_child(spr_rep)
		_grupo_botones_seleccion_3d.add_child(spr_dem)
		_grupo_botones_seleccion_3d.add_child(spr_mov)
		_botones_3d_refs["reemplazar"] = spr_rep
		_botones_3d_refs["demoler"] = spr_dem
		_botones_3d_refs["mover"] = spr_mov

func fijar_preview_pendiente(pos_mundo: Vector3) -> void:
	_asegurar_botones_3d_ciudad()
	pos_preview_pendiente = pos_mundo
	preview_pendiente_activa = true
	actualizar_cursor_objeto(pos_mundo, true)

func limpiar_preview_pendiente() -> void:
	preview_pendiente_activa = false
	if is_instance_valid(_grupo_botones_preview_3d):
		_grupo_botones_preview_3d.visible = false

func actualizar_posiciones_botones_3d(cam: Camera3D) -> void:
	var ver_prev := is_instance_valid(_grupo_botones_preview_3d) and _grupo_botones_preview_3d.visible
	var ver_sel := is_instance_valid(_grupo_botones_seleccion_3d) and _grupo_botones_seleccion_3d.visible
	if not ver_prev and not ver_sel:
		return
	if not is_instance_valid(cam):
		return
	var right_vec := cam.global_transform.basis.x.normalized()
	if ver_prev:
		var centro_p := _grupo_botones_preview_3d.global_position
		var dist_p := cam.global_position.distance_to(centro_p)
		var hacia_cam_p := (cam.global_position - centro_p).normalized() * minf(dist_p * 0.08, 3.5)
		var sep_p := maxf(dist_p * 0.042, 1.4)
		var s_ok: Sprite3D = _botones_3d_refs.get("aceptar")
		var s_no: Sprite3D = _botones_3d_refs.get("cancelar")
		if is_instance_valid(s_ok) and s_ok.visible:
			s_ok.global_position = centro_p + hacia_cam_p - right_vec * sep_p
		if is_instance_valid(s_no):
			var offset_no := (right_vec * sep_p) if (is_instance_valid(s_ok) and s_ok.visible) else Vector3.ZERO
			s_no.global_position = centro_p + hacia_cam_p + offset_no

	if is_instance_valid(_grupo_botones_seleccion_3d) and _grupo_botones_seleccion_3d.visible:
		if is_instance_valid(objeto_seleccionado):
			var aabb_s := _calcular_aabb_objeto(objeto_seleccionado)
			var h_s := maxf(aabb_s.end.y, 4.5) + 3.8
			_grupo_botones_seleccion_3d.global_position = objeto_seleccionado.global_position + Vector3(0.0, h_s, 0.0)
		var centro_s := _grupo_botones_seleccion_3d.global_position
		var dist_s := cam.global_position.distance_to(centro_s)
		var hacia_cam_s := (cam.global_position - centro_s).normalized() * minf(dist_s * 0.08, 3.5)
		var sep_s := maxf(dist_s * 0.062, 2.0)
		var s_rep: Sprite3D = _botones_3d_refs.get("reemplazar")
		var s_dem: Sprite3D = _botones_3d_refs.get("demoler")
		var s_mov: Sprite3D = _botones_3d_refs.get("mover")
		if is_instance_valid(s_rep):
			s_rep.global_position = centro_s + hacia_cam_s - right_vec * sep_s
		if is_instance_valid(s_dem):
			s_dem.global_position = centro_s + hacia_cam_s
		if is_instance_valid(s_mov):
			s_mov.global_position = centro_s + hacia_cam_s + right_vec * sep_s

func procesar_clic_botones_3d(pos_pantalla: Vector2, cam: Camera3D) -> String:
	if not is_instance_valid(cam):
		return ""
	var vp_h := maxf(cam.get_viewport().get_visible_rect().size.y, 400.0)
	var radio_hit := vp_h * 0.052
	var candidatos: Array[String] = []
	if is_instance_valid(_grupo_botones_preview_3d) and _grupo_botones_preview_3d.visible:
		candidatos.append_array(["aceptar", "cancelar"])
	if is_instance_valid(_grupo_botones_seleccion_3d) and _grupo_botones_seleccion_3d.visible:
		candidatos.append_array(["reemplazar", "demoler", "mover"])
	for clave in candidatos:
		var spr: Sprite3D = _botones_3d_refs.get(clave)
		if not is_instance_valid(spr) or not spr.visible:
			continue
		var pos_w := spr.global_position
		if cam.is_position_behind(pos_w):
			continue
		var p_scr := cam.unproject_position(pos_w)
		if pos_pantalla.distance_to(p_scr) <= radio_hit:
			return clave
	return ""

func reemplazar_objeto_seleccionado_automatico() -> bool:
	if not is_instance_valid(objeto_seleccionado):
		return false
	if objeto_seleccionado.get_meta("es_casa_modular", false):
		var nueva_cfg := generar_config_modular_aleatoria("01_Residencial", 7.4, 8.6)
		GeneradorCasaModular.reconstruir_casa(objeto_seleccionado, nueva_cfg)
		var aabb_n := _calcular_aabb_objeto(objeto_seleccionado)
		_actualizar_caja_delimitadora(aabb_n)
		objeto_seleccionado_cambiado.emit(true, obtener_datos_objeto_seleccionado())
		return true

	# Para edificios no modulares, alternar con casa modular procedural nueva en la misma posición y rotación
	var pos_ant := objeto_seleccionado.global_position
	var rot_ant := objeto_seleccionado.rotation_degrees.y
	var cfg_alt := generar_config_modular_aleatoria("01_Residencial", 7.4, 8.6)
	var nuevo := GeneradorCasaModular.crear_casa(cfg_alt)
	if not nuevo:
		return false
	nuevo.set_meta("id_modelo", "casa_modular")
	nuevo.set_meta("es_casa_modular", true)
	nuevo.global_position = pos_ant
	nuevo.rotation_degrees.y = rot_ant
	_contenedor_objetos.add_child(nuevo)
	_objetos_en_escena.append(nuevo)
	eliminar_objeto(objeto_seleccionado)
	seleccionar_objeto_en_escena(nuevo)
	return true

func colocar_objeto(pos_mundo: Vector3) -> Node3D:
	if modo_demolicion:
		return null
		
	var xf_snap := calcular_transform_snap(pos_mundo)
	var nuevo_obj = _instanciar_modelo_actual()
	_contenedor_objetos.add_child(nuevo_obj)
	nuevo_obj.global_position = xf_snap["pos"]
	nuevo_obj.rotation_degrees.y = float(xf_snap["rot_y"])
	nuevo_obj.set_meta("es_objeto_ciudad", true)
	var id_col: String = str(nuevo_obj.get_meta("id_modelo", id_objeto_seleccionado))
	if id_col == "garaje_camiones":
		_nivelar_terreno_para_garaje(nuevo_obj)
	elif id_col in ["zona_carga", "zona_descarga", "zona_alquiler_trailer"]:
		_nivelar_terreno_para_zona(nuevo_obj, id_col)
	elif id_col == "casa_modular" or nuevo_obj.get_meta("es_casa_modular", false):
		_agregar_base_concreto_casa(nuevo_obj)
	nuevo_obj.set_meta("radio_huella", _obtener_radio_huella(nuevo_obj))
	
	_objetos_en_escena.append(nuevo_obj)
	_aplicar_visibilidad_nodo(nuevo_obj)
	objeto_colocado.emit(nuevo_obj)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return nuevo_obj

func reemplazar_objeto_en_sitio(obj_antiguo: Node3D, nuevo_id: String) -> Node3D:
	if not is_instance_valid(obj_antiguo) or not _contenedor_objetos:
		return null
	var pos := obj_antiguo.global_position
	var rot_y := obj_antiguo.rotation_degrees.y
	var era_sel := (objeto_seleccionado == obj_antiguo)
	if era_sel:
		deseleccionar_objeto()
	_objetos_en_escena.erase(obj_antiguo)
	obj_antiguo.queue_free()

	id_objeto_seleccionado = nuevo_id
	var nuevo_obj := _instanciar_modelo_actual()
	_contenedor_objetos.add_child(nuevo_obj)
	nuevo_obj.global_position = pos
	nuevo_obj.rotation_degrees.y = rot_y
	nuevo_obj.set_meta("es_objeto_ciudad", true)
	if nuevo_id in ["garaje_camiones", "garaje_doble", "garaje_terminal", "garaje_moderno"]:
		_nivelar_terreno_para_garaje(nuevo_obj)
	elif nuevo_id in ["zona_carga", "zona_descarga", "zona_alquiler_trailer"]:
		_nivelar_terreno_para_zona(nuevo_obj, nuevo_id)
	nuevo_obj.set_meta("radio_huella", _obtener_radio_huella(nuevo_obj))
	_objetos_en_escena.append(nuevo_obj)
	_aplicar_visibilidad_nodo(nuevo_obj)
	if era_sel:
		seleccionar_objeto_en_escena(nuevo_obj)
	_recrear_preview_fantasma()
	lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return nuevo_obj

func buscar_objeto_por_rayo(ray_origen: Vector3, ray_dir: Vector3, pos_terreno: Vector3, radio_fallback: float = 6.5) -> Node3D:
	var mejor_obj: Node3D = null
	var menor_dist_cam: float = INF

	for obj in _objetos_en_escena:
		if not is_instance_valid(obj):
			continue
		var aabb_local := _calcular_aabb_objeto(obj)
		var xf := obj.global_transform
		var aabb_mundo := AABB(xf * aabb_local.position, Vector3.ZERO)
		for ix in 2:
			for iy in 2:
				for iz in 2:
					var esquina := Vector3(
						aabb_local.position.x if ix == 0 else aabb_local.end.x,
						aabb_local.position.y if iy == 0 else aabb_local.end.y,
						aabb_local.position.z if iz == 0 else aabb_local.end.z
					)
					aabb_mundo = aabb_mundo.expand(xf * esquina)
		aabb_mundo = aabb_mundo.grow(0.9)
		var hit = aabb_mundo.intersects_ray(ray_origen, ray_dir)
		if hit != null:
			var d_cam := ray_origen.distance_squared_to(hit)
			if d_cam < menor_dist_cam:
				menor_dist_cam = d_cam
				mejor_obj = obj

	if mejor_obj != null:
		return mejor_obj

	var cercano := buscar_objeto_cercano(pos_terreno, radio_fallback)
	if cercano != null:
		return cercano

	# Si se tocó un árbol del Pincel de Bosque (MultiMesh), promoverlo a objeto editable
	return _extraer_arbol_multimesh_cercano(ray_origen, ray_dir, pos_terreno, 5.5)

func _extraer_arbol_multimesh_cercano(ray_origen: Vector3, ray_dir: Vector3, pos_terreno: Vector3, radio_max: float) -> Node3D:
	var mejor_id := ""
	var mejor_idx := -1
	var menor_d2 := radio_max * radio_max
	var dir_n := ray_dir.normalized()

	for id_mod in _transforms_por_modelo.keys():
		var arr: Array = _transforms_por_modelo[id_mod]
		for idx in arr.size():
			var tf: Transform3D = arr[idx]
			var pos_inst: Vector3 = tf.origin
			# Distancia al punto de terreno o al rayo (para copas altas)
			var d2_terreno := Vector2(pos_inst.x - pos_terreno.x, pos_inst.z - pos_terreno.z).length_squared()
			var centro_copa := pos_inst + Vector3(0, 5.0, 0)
			var t_proj := maxf(0.0, (centro_copa - ray_origen).dot(dir_n))
			var d2_rayo := (ray_origen + dir_n * t_proj).distance_squared_to(centro_copa)
			var d2 := minf(d2_terreno, d2_rayo)
			if d2 < menor_d2:
				menor_d2 = d2
				mejor_id = id_mod
				mejor_idx = idx

	if mejor_idx == -1 or mejor_id.is_empty():
		return null

	var arr_sel: Array = _transforms_por_modelo[mejor_id]
	var tf_sel: Transform3D = arr_sel[mejor_idx]
	arr_sel.remove_at(mejor_idx)
	_transforms_por_modelo[mejor_id] = arr_sel
	_actualizar_buffer_multimesh(mejor_id)

	var nuevo_obj := GeneradorModelosCiudad.crear_instancia_objeto(mejor_id)
	_contenedor_objetos.add_child(nuevo_obj)
	nuevo_obj.global_transform = tf_sel
	nuevo_obj.set_meta("es_objeto_ciudad", true)
	nuevo_obj.set_meta("id_modelo", mejor_id)
	_objetos_en_escena.append(nuevo_obj)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return nuevo_obj

func buscar_objeto_cercano(pos_mundo: Vector3, radio_deteccion: float = 4.0) -> Node3D:
	var mejor_obj: Node3D = null
	var menor_dist: float = radio_deteccion * radio_deteccion
	for obj in _objetos_en_escena:
		if is_instance_valid(obj):
			var dist = obj.global_position.distance_squared_to(pos_mundo)
			if dist < menor_dist:
				menor_dist = dist
				mejor_obj = obj
	return mejor_obj

func demoler_en_posicion(pos_mundo: Vector3, radio_deteccion: float = 4.0) -> bool:
	var mejor_obj: Node3D = null
	var menor_dist: float = radio_deteccion * radio_deteccion
	
	for obj in _objetos_en_escena:
		if is_instance_valid(obj):
			var dist = obj.global_position.distance_squared_to(pos_mundo)
			if dist < menor_dist:
				menor_dist = dist
				mejor_obj = obj
				
	if mejor_obj != null:
		if mejor_obj == objeto_seleccionado:
			objeto_seleccionado = null
		var pos = mejor_obj.global_position
		_objetos_en_escena.erase(mejor_obj)
		mejor_obj.queue_free()
		objeto_demolido.emit(pos)
		lista_objetos_actualizada.emit(_objetos_en_escena.size())
		return true
		
	return false

func eliminar_objeto(obj: Node3D) -> bool:
	if not is_instance_valid(obj):
		return false
	if obj == objeto_seleccionado:
		deseleccionar_objeto()
	var pos := obj.global_position
	_objetos_en_escena.erase(obj)
	obj.queue_free()
	objeto_demolido.emit(pos)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return true

func demoler_en_radio(pos_mundo: Vector3, radio: float = 8.0) -> int:
	var eliminados := 0
	for i in range(_objetos_en_escena.size() - 1, -1, -1):
		var obj := _objetos_en_escena[i]
		if not is_instance_valid(obj):
			_objetos_en_escena.remove_at(i)
			continue
		if obj.global_position.distance_to(pos_mundo) <= radio:
			if obj == objeto_seleccionado:
				objeto_seleccionado = null
			_objetos_en_escena.remove_at(i)
			obj.queue_free()
			eliminados += 1
	if eliminados > 0:
		objeto_demolido.emit(pos_mundo)
		lista_objetos_actualizada.emit(_objetos_en_escena.size())
	return eliminados

func obtener_id_en_posicion(pos_mundo: Vector3, radio: float = 6.0) -> String:
	var obj := buscar_objeto_cercano(pos_mundo, radio)
	if is_instance_valid(obj):
		return str(obj.get_meta("id_modelo", ""))
	return ""

var _mat_base_concreto_casa: StandardMaterial3D = null

func _agregar_base_concreto_casa(obj: Node3D) -> void:
	if not is_instance_valid(obj):
		return
	var prev_base := obj.get_node_or_null("BaseConcretoCasa")
	if prev_base:
		obj.remove_child(prev_base)
		prev_base.queue_free()

	var aabb := _calcular_aabb_objeto(obj)
	_nivelar_terreno_para_casa_modular(obj, aabb)

	# Los conjuntos ya poseen su propio césped, andenes y parqueadero asfaltado a nivel y=0.015..0.046
	if obj.get_node_or_null("ConjuntoResidencial") != null:
		return

	var sx := maxf(8.2, aabb.size.x + 2.4)
	var sz := maxf(10.5, aabb.size.z + 4.2)
	var cx := aabb.position.x + aabb.size.x * 0.5
	var cz := aabb.position.z + aabb.size.z * 0.5 + 1.0

	if not _mat_base_concreto_casa:
		_mat_base_concreto_casa = StandardMaterial3D.new()
		_mat_base_concreto_casa.albedo_color = Color(0.60, 0.60, 0.58)
		_mat_base_concreto_casa.roughness = 0.88
		_mat_base_concreto_casa.metallic = 0.0

	var mi := MeshInstance3D.new()
	mi.name = "BaseConcretoCasa"
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, 0.60, sz)
	mi.mesh = bm
	mi.material_override = _mat_base_concreto_casa
	# Tope a +0.15m para nivelarse y unirse con la acera (+0.165m), enterrado -0.45m
	mi.position = Vector3(cx, -0.15, cz)
	obj.add_child(mi)

func _nivelar_terreno_para_casa_modular(obj: Node3D, aabb: AABB) -> void:
	if not is_instance_valid(obj) or not controlador_terreno:
		return
	var min_lx := aabb.position.x - 1.0
	var max_lx := aabb.position.x + aabb.size.x + 1.0
	var min_lz := aabb.position.z - 1.0
	var max_lz := aabb.position.z + aabb.size.z + 1.0
	var cx := (min_lx + max_lx) * 0.5
	var cz := (min_lz + max_lz) * 0.5

	var max_h := obj.global_position.y
	if controlador_terreno.has_method("obtener_altura"):
		var xf := obj.global_transform
		for off_v in [
			Vector3(min_lx, 0, min_lz), Vector3(max_lx, 0, min_lz),
			Vector3(min_lx, 0, max_lz), Vector3(max_lx, 0, max_lz),
			Vector3(cx, 0, cz)
		]:
			var p_w: Vector3 = xf * (off_v as Vector3)
			var h := float(controlador_terreno.obtener_altura(p_w))
			if h > max_h:
				max_h = h
		obj.global_position.y = max_h + 0.04

	var terrain = controlador_terreno.get("terrain")
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return
	var t_data = terrain.data
	var step: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var xf_inv := obj.global_transform.affine_inverse()
	var centro := obj.global_position
	var radio_b: float = maxf(aabb.size.x, aabb.size.z) * 0.8 + 4.0
	var min_x := centro.x - radio_b
	var max_x := centro.x + radio_b
	var min_z := centro.z - radio_b
	var max_z := centro.z + radio_b
	var h_target := obj.global_position.y - 0.03
	var x := floorf(min_x / step) * step
	while x <= max_x:
		var z := floorf(min_z / step) * step
		while z <= max_z:
			var p_loc := xf_inv * Vector3(x, centro.y, z)
			if p_loc.x >= min_lx and p_loc.x <= max_lx and p_loc.z >= min_lz and p_loc.z <= max_lz:
				t_data.set_height(Vector3(x, 0.0, z), h_target)
			z += step
		x += step
	t_data.update_maps(Terrain3DRegion.TYPE_HEIGHT, false, true)

func _nivelar_terreno_para_garaje(obj: Node3D) -> void:
	if not is_instance_valid(obj) or not controlador_terreno:
		return
	var max_h := obj.global_position.y
	if controlador_terreno.has_method("obtener_altura"):
		var xf := obj.global_transform
		for off_v in [Vector3(-5.3, 0, -6.5), Vector3(5.3, 0, -6.5), Vector3(-5.3, 0, 9.0), Vector3(5.3, 0, 9.0), Vector3.ZERO]:
			var off_loc: Vector3 = off_v
			var p_w: Vector3 = xf * off_loc
			var h := float(controlador_terreno.obtener_altura(p_w))
			if h > max_h:
				max_h = h
		obj.global_position.y = max_h + 0.04

	var terrain = controlador_terreno.get("terrain")
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return
	var t_data = terrain.data
	var step: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var xf_inv := obj.global_transform.affine_inverse()
	var centro := obj.global_position
	var min_x := centro.x - 12.0
	var max_x := centro.x + 12.0
	var min_z := centro.z - 12.0
	var max_z := centro.z + 12.0
	var h_target := obj.global_position.y - 0.02
	var x := floorf(min_x / step) * step
	while x <= max_x:
		var z := floorf(min_z / step) * step
		while z <= max_z:
			var p_loc := xf_inv * Vector3(x, centro.y, z)
			if absf(p_loc.x) <= 6.2 and p_loc.z >= -7.2 and p_loc.z <= 9.8:
				t_data.set_height(Vector3(x, 0.0, z), h_target)
			z += step
		x += step
	t_data.update_maps(Terrain3DRegion.TYPE_HEIGHT, false, true)

func _nivelar_terreno_para_zona(obj: Node3D, id_zona: String) -> void:
	if not is_instance_valid(obj) or not controlador_terreno:
		return
	var hw: float = 3.8
	var hl: float = 8.0 if id_zona == "zona_alquiler_trailer" else 6.0
	var max_h := obj.global_position.y
	if controlador_terreno.has_method("obtener_altura"):
		var xf := obj.global_transform
		for off_v in [Vector3(-hw, 0, -hl), Vector3(hw, 0, -hl), Vector3(-hw, 0, hl), Vector3(hw, 0, hl), Vector3.ZERO]:
			var p_w: Vector3 = xf * (off_v as Vector3)
			var h := float(controlador_terreno.obtener_altura(p_w))
			if h > max_h:
				max_h = h
		obj.global_position.y = max_h + 0.04

	var terrain = controlador_terreno.get("terrain")
	if not terrain or not is_instance_valid(terrain) or not terrain.data:
		return
	var t_data = terrain.data
	var step: float = terrain.vertex_spacing if terrain.vertex_spacing > 0.0 else 1.0
	var xf_inv := obj.global_transform.affine_inverse()
	var centro := obj.global_position
	var radio_b: float = maxf(hw, hl) + 2.5
	var min_x := centro.x - radio_b
	var max_x := centro.x + radio_b
	var min_z := centro.z - radio_b
	var max_z := centro.z + radio_b
	var h_target := obj.global_position.y - 0.03
	var x := floorf(min_x / step) * step
	while x <= max_x:
		var z := floorf(min_z / step) * step
		while z <= max_z:
			var p_loc := xf_inv * Vector3(x, centro.y, z)
			if absf(p_loc.x) <= hw and absf(p_loc.z) <= hl:
				t_data.set_height(Vector3(x, 0.0, z), h_target)
			z += step
		x += step
	t_data.update_maps(Terrain3DRegion.TYPE_HEIGHT, false, true)

var distancia_visibilidad: float = 550.0

func aplicar_distancia_visibilidad(dist: float) -> void:
	distancia_visibilidad = clampf(dist, 120.0, 2200.0)
	for obj in _objetos_en_escena:
		if is_instance_valid(obj):
			_aplicar_visibilidad_nodo(obj)
	var sm := get_node_or_null("/root/SettingsManager")
	var sombras_off := (sm != null and (int(sm.get("current_sombras")) == 0 or bool(sm.get("modo_bajo_ram"))))
	for id_m in _multimeshes_por_modelo:
		var mmi: MultiMeshInstance3D = _multimeshes_por_modelo[id_m]
		if is_instance_valid(mmi):
			# Un MultiMeshInstance3D agrupa árboles de todo el mapa alrededor de (0,0,0);
			# no usar visibility_range_end aquí o desaparecerán árboles lejanos al acercarse a ellos.
			mmi.visibility_range_begin = 0.0
			mmi.visibility_range_begin_margin = 0.0
			mmi.visibility_range_end = 0.0
			mmi.visibility_range_end_margin = 0.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			if sombras_off:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _aplicar_visibilidad_nodo(raiz: Node) -> void:
	var es_prop_pequeno := false
	if raiz is Node3D and raiz.has_meta("radio_huella"):
		es_prop_pequeno = float(raiz.get_meta("radio_huella")) <= 3.0
	var dist_efectiva := minf(distancia_visibilidad * 0.65, 180.0) if es_prop_pequeno else distancia_visibilidad
	var es_movil := OS.has_feature("android") or OS.has_feature("ios")
	var sm := get_node_or_null("/root/SettingsManager")
	var es_bajo := (sm != null and (int(sm.get("current_calidad")) == 0 or bool(sm.get("modo_bajo_ram"))))
	var pila: Array[Node] = [raiz]
	while not pila.is_empty():
		var cur: Node = pila.pop_back()
		for ch in cur.get_children():
			pila.append(ch)
		if cur is GeometryInstance3D:
			var gi := cur as GeometryInstance3D
			gi.visibility_range_begin = 0.0
			gi.visibility_range_begin_margin = 0.0
			gi.visibility_range_end = dist_efectiva
			gi.visibility_range_end_margin = 20.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			if (es_movil or es_bajo) and es_prop_pequeno:
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_asegurar_oclusor_edificio(raiz)

func _asegurar_oclusor_edificio(raiz: Node) -> void:
	if not (raiz is Node3D):
		return
	var r3 := raiz as Node3D
	if r3.get_meta("es_casa_modular", false) or r3.has_node("OclusorCasa") or r3.has_node("OclusorEdificio"):
		return
	var id_m := str(r3.get_meta("id_modelo", "")).to_lower()
	var nom := r3.name.to_lower()
	for excl in ["arbol", "palmera", "arbusto", "roca", "pasto", "cesped", "poste", "semaforo", "cono", "valla", "puente", "tunel", "vehiculo", "camion", "auto", "barrera"]:
		if excl in id_m or excl in nom:
			return
	var aabb := _calcular_aabb_objeto(r3)
	if aabb.size.x < 4.5 or aabb.size.y < 3.0 or aabb.size.z < 4.5:
		return
	var occ := OccluderInstance3D.new()
	occ.name = "OclusorEdificio"
	var box := BoxOccluder3D.new()
	box.size = Vector3(aabb.size.x * 0.84, aabb.size.y * 0.82, aabb.size.z * 0.84)
	occ.occluder = box
	occ.position = aabb.get_center()
	r3.add_child(occ)

func _obtener_radio_huella(obj: Node3D) -> float:
	if not is_instance_valid(obj):
		return 4.0
	if obj.has_meta("radio_huella"):
		return float(obj.get_meta("radio_huella"))
	var aabb := _calcular_aabb_objeto(obj)
	var r := clampf(maxf(aabb.size.x, aabb.size.z) * 0.52, 2.5, 16.0)
	obj.set_meta("radio_huella", r)
	return r

func hay_colision_huella(pos: Vector3, radio_nuevo: float, extras: Array = [], margen: float = 0.4, ignorar_obj: Node3D = null) -> bool:
	var p2 := Vector2(pos.x, pos.z)
	for obj in _objetos_en_escena:
		if not is_instance_valid(obj) or obj == ignorar_obj:
			continue
		var r_ex := _obtener_radio_huella(obj)
		var d := p2.distance_to(Vector2(obj.global_position.x, obj.global_position.z))
		if d < (radio_nuevo + r_ex + margen):
			return true
	for obj in extras:
		if not is_instance_valid(obj) or obj == ignorar_obj:
			continue
		var r_ex := _obtener_radio_huella(obj)
		var d := p2.distance_to(Vector2(obj.global_position.x, obj.global_position.z))
		if d < (radio_nuevo + r_ex + margen):
			return true
	return false

func _existe_objeto_cerca(pos: Vector3, min_dist: float, extras: Array = []) -> bool:
	return hay_colision_huella(pos, min_dist * 0.5, extras, 0.0)

func _obtener_rotacion_hacia_via_cercana(pos: Vector3, max_dist: float = 24.0) -> Dictionary:
	if not controlador_carreteras or not controlador_carreteras.get("road_container") or not is_instance_valid(controlador_carreteras.road_container):
		return {"encontrada": false, "rot_y": float(randi() % 4) * 90.0}
	var rc = controlador_carreteras.road_container
	var mejor_d := max_dist
	var mejor_pt := Vector3.ZERO
	for seg_obj in rc.get_segments():
		var seg := seg_obj as Node3D
		if not is_instance_valid(seg):
			continue
		var curve := seg.get("curve") as Curve3D
		if not curve:
			continue
		var loc := seg.to_local(pos) if seg.is_inside_tree() else (pos - seg.position)
		var cl := curve.get_closest_point(loc)
		var wp := seg.to_global(cl) if seg.is_inside_tree() else (seg.position + cl)
		var d := Vector2(pos.x - wp.x, pos.z - wp.z).length()
		if d < mejor_d:
			mejor_d = d
			mejor_pt = wp
	if mejor_d < max_dist:
		var dir := Vector2(mejor_pt.x - pos.x, mejor_pt.z - pos.z)
		if dir.length_squared() > 0.01:
			return {"encontrada": true, "rot_y": rad_to_deg(atan2(dir.x, dir.y))}
	return {"encontrada": false, "rot_y": float(randi() % 4) * 90.0}

func generar_config_modular_aleatoria(seccion_id: String = "01_Residencial", ancho_max: float = 7.4, fondo_max: float = 7.6) -> Dictionary:
	var presets: Array[Dictionary] = DatosCasaModular.obtener_presets()
	var presets_limpios: Array[Dictionary] = []
	for pr in presets:
		var c_pr: Dictionary = pr.get("config", {})
		if int(c_pr.get("modulos_conjunto", 1)) <= 1 and not bool(c_pr.get("tiene_porteria", false)) and int(c_pr.get("silos_laterales", 0)) == 0:
			presets_limpios.append(pr)
	var pool := presets_limpios if not presets_limpios.is_empty() else presets
	var cfg: Dictionary = DatosCasaModular.crear_config_defecto()
	if not pool.is_empty():
		var pr: Dictionary = pool[randi() % pool.size()]
		cfg = DatosCasaModular.normalizar_config(pr.get("config", {}))
	var paleta := ["#f4efe6", "#e8d5b7", "#d9c2a3", "#e29578", "#a8dadc", "#f2cc8f", "#d8e2dc", "#cdb4db"]
	cfg["color_fachada"] = paleta[randi() % paleta.size()]
	cfg["ancho"] = clampf(float(cfg.get("ancho", 6.8)), 5.8, ancho_max)
	cfg["fondo"] = clampf(float(cfg.get("fondo", 7.0)), 6.0, fondo_max)
	# Desactivar elementos exteriores que exceden el lote (portería, silos, múltiples módulos, muros perimetrales)
	cfg["tiene_porteria"] = false
	cfg["silos_laterales"] = 0
	cfg["modulos_conjunto"] = 1
	cfg["muelles_carga"] = 0
	cfg["tiene_chimenea_ind"] = false
	cfg["tiene_muro_perimetral"] = false
	cfg["tiene_piscina"] = false
	match seccion_id:
		"02_Comercial":
			cfg["pisos"] = randi_range(2, 3)
			cfg["tipo_puerta"] = 5
			cfg["tipo_ventana_p1"] = 11
			cfg["tiene_garaje"] = false
		"03_Industrial_Logistica":
			cfg["pisos"] = 1
			cfg["mat_fachada"] = 12
			cfg["color_fachada"] = ["#8d99ae", "#a5a58d", "#b56576", "#ced4da"][randi() % 4]
			cfg["tipo_techo"] = "dos_aguas"
			cfg["mat_techo"] = 3
			cfg["tiene_balcon"] = false
		"04_Servicios_Publicos":
			cfg["pisos"] = randi_range(2, 3)
			cfg["color_fachada"] = ["#edf2f4", "#e9ecef", "#f8f9fa"][randi() % 3]
			cfg["tiene_porche"] = true
		_:
			cfg["pisos"] = clampi(int(cfg.get("pisos", 1)) + (randi() % 2), 1, 3)
	return cfg

func generar_casas_automaticas(pos_centro: Vector3, seccion_id: String = "01_Residencial", radio: float = 35.0, cantidad: int = 8, modo: String = "pincel") -> Array[Node3D]:
	var creados: Array[Node3D] = []
	var presets: Array[Dictionary] = DatosCasaModular.obtener_presets()
	var items_sec: Array[Dictionary] = []
	if seccion_id != "modulares":
		items_sec = CargadorBiblioteca.obtener_items_filtrados("01_Edificaciones", seccion_id)

	var candidatos_pos: Array[Dictionary] = [] # {"pos": Vector3, "rot_y": float}
	if modo == "via" and controlador_carreteras and controlador_carreteras.get("road_container") and is_instance_valid(controlador_carreteras.road_container):
		var rc = controlador_carreteras.road_container
		var mejor_seg: Node3D = null
		var mejor_d := 50.0
		for seg_obj in rc.get_segments():
			var seg := seg_obj as Node3D
			if not is_instance_valid(seg):
				continue
			var curve := seg.get("curve") as Curve3D
			if not curve:
				continue
			var loc := seg.to_local(pos_centro) if seg.is_inside_tree() else (pos_centro - seg.position)
			var cl := curve.get_closest_point(loc)
			var wp := seg.to_global(cl) if seg.is_inside_tree() else (seg.position + cl)
			var d := Vector2(pos_centro.x - wp.x, pos_centro.z - wp.z).length()
			if d < mejor_d:
				mejor_d = d
				mejor_seg = seg
		if mejor_seg:
			var curve := mejor_seg.get("curve") as Curve3D
			var largo := curve.get_baked_length()
			var ancho_via := 8.8
			var sp = mejor_seg.get("start_point")
			if controlador_carreteras.has_method("_obtener_ancho_via_punto") and sp != null and is_instance_valid(sp):
				ancho_via = float(controlador_carreteras._obtener_ancho_via_punto(sp))
			var dist_lado := ancho_via * 0.5 + 8.5
			var paso := 8.2
			var off := 4.5
			while off < largo - 4.0 and candidatos_pos.size() < cantidad * 2:
				var p_l := curve.sample_baked(off)
				var p_w := mejor_seg.to_global(p_l) if mejor_seg.is_inside_tree() else (mejor_seg.position + p_l)
				var p2_l := curve.sample_baked(minf(off + 0.5, largo))
				var p2_w := mejor_seg.to_global(p2_l) if mejor_seg.is_inside_tree() else (mejor_seg.position + p2_l)
				var tan := p2_w - p_w
				tan.y = 0.0
				if tan.length_squared() > 0.001:
					tan = tan.normalized()
					var lat := Vector3(-tan.z, 0.0, tan.x)
					for s_v in [-1.0, 1.0]:
						var s: float = float(s_v)
						var cp := p_w + lat * s * (dist_lado + randf_range(-0.6, 1.2))
						var rot_y := rad_to_deg(atan2(-lat.x * s, -lat.z * s))
						candidatos_pos.append({"pos": cp, "rot_y": rot_y})
				off += paso
	else:
		# Muestreo espiral dorado para evitar agrupamientos feos
		var max_intentos := cantidad * 4
		for i in range(max_intentos):
			var frac := float(i + 1) / float(max_intentos)
			var r := radio * sqrt(frac) * randf_range(0.85, 1.05)
			var ang := float(i) * 2.399963 + randf_range(-0.25, 0.25)
			var cp := pos_centro + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
			var info_via := _obtener_rotacion_hacia_via_cercana(cp, 24.0)
			candidatos_pos.append({"pos": cp, "rot_y": float(info_via["rot_y"])})

	var id_prev := id_objeto_seleccionado
	var cfg_prev := config_casa_modular_actual.duplicate(true)
	var rot_prev := rotacion_actual_grados
	var snap_v_prev := snap_carretera_activo
	var snap_g_prev := snap_cuadricula_activo
	snap_carretera_activo = false
	snap_cuadricula_activo = false

	var paleta_fachadas := ["#f4efe6", "#e8d5b7", "#d9c2a3", "#e29578", "#a8dadc", "#f2cc8f", "#d8e2dc", "#cdb4db"]
	for cand in candidatos_pos:
		if creados.size() >= cantidad:
			break
		var pos_c: Vector3 = cand["pos"]
		if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
			pos_c.y = float(controlador_terreno.obtener_altura(pos_c))
		if _existe_objeto_cerca(pos_c, 7.2, creados):
			continue

		config_casa_modular_actual = generar_config_modular_aleatoria(seccion_id, 7.6, 8.0)
		id_objeto_seleccionado = "casa_modular"

		rotacion_actual_grados = float(cand["rot_y"])
		var obj := colocar_objeto(pos_c)
		if obj:
			var r_h := _obtener_radio_huella(obj)
			if hay_colision_huella(pos_c, r_h, creados, 0.35, obj):
				# Evitar superposición: si la malla real choca con otra ya colocada, retirarla
				_objetos_en_escena.erase(obj)
				obj.queue_free()
			else:
				creados.append(obj)

	id_objeto_seleccionado = id_prev
	config_casa_modular_actual = cfg_prev
	rotacion_actual_grados = rot_prev
	snap_carretera_activo = snap_v_prev
	snap_cuadricula_activo = snap_g_prev
	return creados

func generar_cuadra_casas(pos_centro: Vector3, seccion_id: String = "01_Residencial", cols: int = 5, rot_grados: float = 0.0, con_calles: bool = true) -> Array[Node3D]:
	var creados: Array[Node3D] = []
	var presets: Array[Dictionary] = DatosCasaModular.obtener_presets()
	var items_sec: Array[Dictionary] = []
	if seccion_id != "modulares":
		items_sec = CargadorBiblioteca.obtener_items_filtrados("01_Edificaciones", seccion_id)

	var paso_x := 8.4
	var sep_z := 9.4
	var ancho_lote := float(cols) * paso_x
	var rot_rad := deg_to_rad(rot_grados)

	if con_calles and controlador_carreteras:
		var hx := ancho_lote * 0.5 + 8.5
		var hz := sep_z + 7.5
		var esquinas_2d := [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
		var pts_via: Array[Vector3] = []
		for e in esquinas_2d:
			var r: Vector2 = (e as Vector2).rotated(rot_rad)
			var p := pos_centro + Vector3(r.x, 0.0, r.y)
			if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
				p.y = float(controlador_terreno.obtener_altura(p))
			pts_via.append(p)
		if controlador_carreteras.has_method("finalizar_tramo_actual"):
			controlador_carreteras.finalizar_tramo_actual()
		var rps_cuadra: Array = []
		for p_v in pts_via:
			var rp = controlador_carreteras.agregar_punto_carretera(p_v)
			if rp:
				rps_cuadra.append(rp)
		if rps_cuadra.size() >= 4 and controlador_carreteras.has_method("conectar_dos_puntos"):
			controlador_carreteras.conectar_dos_puntos(rps_cuadra[3], rps_cuadra[0])
		if controlador_carreteras.has_method("finalizar_tramo_actual"):
			controlador_carreteras.finalizar_tramo_actual()

	var id_prev := id_objeto_seleccionado
	var cfg_prev := config_casa_modular_actual.duplicate(true)
	var rot_prev := rotacion_actual_grados
	var snap_v_prev := snap_carretera_activo
	var snap_g_prev := snap_cuadricula_activo
	snap_carretera_activo = false
	snap_cuadricula_activo = false
	var paleta := ["#f4efe6", "#e8d5b7", "#d9c2a3", "#e29578", "#a8dadc", "#f2cc8f", "#d8e2dc", "#cdb4db"]

	for fila in range(2):
		var z_off := -sep_z * 0.5 if fila == 0 else sep_z * 0.5
		var rot_fila := 180.0 if fila == 0 else 0.0
		for c_i in range(cols):
			var x_off := (float(c_i) - float(cols - 1) * 0.5) * paso_x
			var rel := Vector2(x_off, z_off).rotated(rot_rad)
			var pos_c := pos_centro + Vector3(rel.x, 0.0, rel.y)
			if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
				pos_c.y = float(controlador_terreno.obtener_altura(pos_c))
			config_casa_modular_actual = generar_config_modular_aleatoria(seccion_id, 7.2, 7.6)
			id_objeto_seleccionado = "casa_modular"
			rotacion_actual_grados = rot_fila - rot_grados
			var obj := colocar_objeto(pos_c)
			if obj:
				var r_h := _obtener_radio_huella(obj)
				if hay_colision_huella(pos_c, r_h, creados, 0.25, obj):
					_objetos_en_escena.erase(obj)
					obj.queue_free()
				else:
					creados.append(obj)

	id_objeto_seleccionado = id_prev
	config_casa_modular_actual = cfg_prev
	rotacion_actual_grados = rot_prev
	snap_carretera_activo = snap_v_prev
	snap_cuadricula_activo = snap_g_prev
	return creados

func limpiar_todos_los_objetos() -> void:
	objeto_seleccionado = null
	limpiar_vegetacion_multimesh()
	limpiar_zonas_rojas()
	for obj in _objetos_en_escena:
		if is_instance_valid(obj):
			obj.queue_free()
	_objetos_en_escena.clear()
	lista_objetos_actualizada.emit(0)

func _crear_preview_fantasma() -> void:
	_recrear_preview_fantasma()

func _recrear_preview_fantasma() -> void:
	_preview_tint_rojo = false
	preview_superpuesta = false
	if _preview_fantasma and is_instance_valid(_preview_fantasma):
		_preview_fantasma.queue_free()
		
	_preview_fantasma = _instanciar_modelo_actual()
	_preview_fantasma.name = "PreviewFantasma"
	
	# Desactivar colisiones del preview y aplicar material translúcido holográfico
	_desactivar_colisiones_y_holograma(_preview_fantasma)
	_preview_fantasma.visible = false
	add_child(_preview_fantasma)

func _desactivar_colisiones_y_holograma(nodo: Node) -> void:
	if nodo is CollisionShape3D or nodo is CollisionPolygon3D:
		nodo.disabled = true
	elif nodo is MeshInstance3D:
		var mi: MeshInstance3D = nodo
		if mi.mesh and mi.mesh.get_surface_count() > 0:
			for s in range(mi.mesh.get_surface_count()):
				var orig_mat = mi.get_surface_override_material(s)
				if not orig_mat:
					orig_mat = mi.mesh.surface_get_material(s)
					
				var mat_holo := StandardMaterial3D.new()
				mat_holo.albedo_color = Color(0.88, 0.68, 0.28, 0.65) # Automotive Instrument Amber
				mat_holo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat_holo.cull_mode = BaseMaterial3D.CULL_DISABLED
				
				if orig_mat is StandardMaterial3D and orig_mat.albedo_texture != null:
					mat_holo.albedo_texture = orig_mat.albedo_texture
					mat_holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat_holo.alpha_scissor_threshold = 0.4
				else:
					mat_holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					
				mi.set_surface_override_material(s, mat_holo)
		else:
			var mat_holo := StandardMaterial3D.new()
			mat_holo.albedo_color = Color(0.88, 0.68, 0.28, 0.55)
			mat_holo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_holo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = mat_holo
		
	for hijo in nodo.get_children():
		_desactivar_colisiones_y_holograma(hijo)

func serializar_objetos() -> Array:
	var lista: Array = []
	for obj in _objetos_en_escena:
		if is_instance_valid(obj) and not obj.is_queued_for_deletion():
			var id_mod = obj.get_meta("id_modelo", "casa_suburbana")
			var item_dict: Dictionary = {
				"id": id_mod,
				"posicion": [snappedf(obj.global_position.x, 0.001), snappedf(obj.global_position.y, 0.001), snappedf(obj.global_position.z, 0.001)],
				"rotacion_y": snappedf(obj.rotation_degrees.y, 0.01)
			}
			if absf(obj.rotation_degrees.z) > 0.01:
				item_dict["rotacion_z"] = snappedf(obj.rotation_degrees.z, 0.01)
			if not obj.scale.is_equal_approx(Vector3.ONE):
				item_dict["escala"] = [snappedf(obj.scale.x, 0.001), snappedf(obj.scale.y, 0.001), snappedf(obj.scale.z, 0.001)]
			var off_y := float(obj.get_meta("offset_y", 0.0))
			if absf(off_y) > 0.001:
				item_dict["offset_y"] = snappedf(off_y, 0.001)
			if obj.has_meta("config_casa"):
				item_dict["config_casa"] = obj.get_meta("config_casa")
			lista.append(item_dict)
	return lista

func agregar_objeto_desde_dict(d: Dictionary) -> Node3D:
	var id_mod: String = str(d.get("id", "casa_suburbana"))
	var pos_arr = d.get("posicion", [0, 0, 0])
	var rot_y: float = float(d.get("rotacion_y", 0.0))
	var rot_z: float = float(d.get("rotacion_z", 0.0))
	var off_y: float = float(d.get("offset_y", 0.0))

	var obj: Node3D
	if id_mod == "casa_modular" and d.has("config_casa") and d["config_casa"] is Dictionary:
		obj = GeneradorCasaModular.crear_casa(d["config_casa"])
		obj.set_meta("config_casa", (d["config_casa"] as Dictionary).duplicate(true))
		obj.set_meta("es_casa_modular", true)
	else:
		obj = GeneradorModelosCiudad.crear_instancia_objeto(id_mod)
	if not obj:
		return null
	_contenedor_objetos.add_child(obj)
	if pos_arr is Array and pos_arr.size() >= 3:
		obj.global_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	obj.rotation_degrees.y = rot_y
	obj.rotation_degrees.z = rot_z
	var esc_arr = d.get("escala", null)
	if esc_arr is Array and esc_arr.size() >= 3:
		obj.scale = Vector3(float(esc_arr[0]), float(esc_arr[1]), float(esc_arr[2]))
	obj.set_meta("id_modelo", id_mod)
	obj.set_meta("offset_y", off_y)
	obj.set_meta("es_objeto_ciudad", true)
	if _cache_radio_huella.has(id_mod) and id_mod != "casa_modular":
		obj.set_meta("radio_huella", float(_cache_radio_huella[id_mod]))
	else:
		var r_huella := _obtener_radio_huella(obj)
		obj.set_meta("radio_huella", r_huella)
		if id_mod != "casa_modular":
			_cache_radio_huella[id_mod] = r_huella
	_objetos_en_escena.append(obj)
	return obj

var _token_carga_objetos: int = 0
var _cache_radio_huella: Dictionary = {}

func deserializar_objetos(lista: Array) -> void:
	_token_carga_objetos += 1
	limpiar_todos_los_objetos()
	for d in lista:
		if not (d is Dictionary):
			continue
		agregar_objeto_desde_dict(d)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())

func deserializar_objetos_progresivo(lista: Array, on_progreso: Callable = Callable(), presupuesto_ms: int = 10, lote_max: int = 3, centro_prioridad: Vector3 = Vector3.INF) -> void:
	_token_carga_objetos += 1
	var mi_token: int = _token_carga_objetos
	limpiar_todos_los_objetos()
	var total: int = lista.size()
	if total == 0:
		lista_objetos_actualizada.emit(0)
		return

	# Ordenar por distancia al jugador/spawn para que lo cercano cargue primero
	var ordenada: Array = lista.duplicate()
	if centro_prioridad.is_finite():
		ordenada.sort_custom(func(a, b) -> bool:
			var pa = a.get("posicion", [0, 0, 0]) if a is Dictionary else [0, 0, 0]
			var pb = b.get("posicion", [0, 0, 0]) if b is Dictionary else [0, 0, 0]
			var va := Vector3(float(pa[0]), float(pa[1]), float(pa[2])) if (pa is Array and pa.size() >= 3) else Vector3.ZERO
			var vb := Vector3(float(pb[0]), float(pb[1]), float(pb[2])) if (pb is Array and pb.size() >= 3) else Vector3.ZERO
			return va.distance_squared_to(centro_prioridad) < vb.distance_squared_to(centro_prioridad)
		)

	var procesados: int = 0
	var en_lote: int = 0
	var t_inicio: int = Time.get_ticks_msec()
	for d in ordenada:
		if mi_token != _token_carga_objetos:
			return
		procesados += 1
		if d is Dictionary:
			agregar_objeto_desde_dict(d)
			en_lote += 1
		if en_lote >= lote_max or (Time.get_ticks_msec() - t_inicio) >= presupuesto_ms:
			if on_progreso.is_valid():
				on_progreso.call(procesados, total)
			await get_tree().process_frame
			en_lote = 0
			t_inicio = Time.get_ticks_msec()
	if mi_token != _token_carga_objetos:
		return
	if on_progreso.is_valid():
		on_progreso.call(total, total)
	lista_objetos_actualizada.emit(_objetos_en_escena.size())


## Carga en 2 fases para entrar casi al instante en mapas grandes:
## Fase 1 (bloqueante en pantalla de carga): instancia solo objetos dentro de `radio_cercano_m` del spawn (lotes rápidos de 85ms).
## Fase 2 (segundo plano sin congelar): streamea los objetos lejanos a 6ms/frame mientras el jugador ya conduce.
func deserializar_objetos_2fases(lista: Array, centro_prioridad: Vector3, radio_cercano_m: float = 260.0, on_progreso: Callable = Callable()) -> void:
	_token_carga_objetos += 1
	var mi_token: int = _token_carga_objetos
	limpiar_todos_los_objetos()
	var total: int = lista.size()
	if total == 0:
		lista_objetos_actualizada.emit(0)
		return

	var radio_sq := radio_cercano_m * radio_cercano_m
	var cercanos: Array = []
	var lejanos: Array = []
	var usar_centro := centro_prioridad.is_finite()
	for d in lista:
		if not (d is Dictionary):
			continue
		if not usar_centro:
			cercanos.append(d)
			continue
		var pa = d.get("posicion", [0, 0, 0])
		var va := Vector3(float(pa[0]), float(pa[1]), float(pa[2])) if (pa is Array and pa.size() >= 3) else Vector3.ZERO
		if va.distance_squared_to(centro_prioridad) <= radio_sq:
			cercanos.append(d)
		else:
			lejanos.append({"d": d, "dsq": va.distance_squared_to(centro_prioridad)})

	# Fase 1: Instanciar zona cercana con presupuesto amplio (85ms) para entrar rápido
	var total_f1 := cercanos.size()
	var proc := 0
	var t_ini := Time.get_ticks_msec()
	for d in cercanos:
		if mi_token != _token_carga_objetos:
			return
		agregar_objeto_desde_dict(d)
		proc += 1
		if (Time.get_ticks_msec() - t_ini) >= 85:
			if on_progreso.is_valid():
				on_progreso.call(proc, maxi(total_f1, 1))
			await get_tree().process_frame
			t_ini = Time.get_ticks_msec()

	if mi_token != _token_carga_objetos:
		return
	if on_progreso.is_valid():
		on_progreso.call(maxi(total_f1, 1), maxi(total_f1, 1))
	lista_objetos_actualizada.emit(_objetos_en_escena.size())

	# Fase 2: Streaming en segundo plano de objetos lejanos (ordenados de más cerca a más lejos)
	if not lejanos.is_empty():
		lejanos.sort_custom(func(a, b) -> bool: return float(a["dsq"]) < float(b["dsq"]))
		call_deferred("_stream_objetos_fondo", lejanos, mi_token)


func _stream_objetos_fondo(lejanos: Array, mi_token: int) -> void:
	var idx := 0
	var total := lejanos.size()
	while idx < total:
		if not is_inside_tree() or mi_token != _token_carga_objetos:
			return
		var t_frame := Time.get_ticks_msec()
		var hechos := 0
		while idx < total and hechos < 4 and (Time.get_ticks_msec() - t_frame) < 6:
			agregar_objeto_desde_dict(lejanos[idx]["d"])
			idx += 1
			hechos += 1
		await get_tree().process_frame
	if is_inside_tree() and mi_token == _token_carga_objetos:
		lista_objetos_actualizada.emit(_objetos_en_escena.size())


# ── SISTEMA DE DISPERSIÓN DE VEGETACIÓN EN MASA (MULTIMESH) ──────────

func alternar_modo_dispersion(activo: bool) -> void:
	modo_pincel_dispersion = activo
	if _preview_anillo_dispersion:
		_preview_anillo_dispersion.visible = (activo or modo_zona_roja_arboleda) and not modo_demolicion

func establecer_radio_dispersion(r: float) -> void:
	radio_pincel_dispersion = clampf(r, 4.0, 60.0)
	if _preview_anillo_dispersion:
		_preview_anillo_dispersion.scale = Vector3(radio_pincel_dispersion, 1.0, radio_pincel_dispersion)

func establecer_densidad_dispersion(d: int) -> void:
	densidad_pincel_dispersion = clampi(d, 1, 40)

func alternar_modo_zona_roja_arboleda(activo: bool) -> void:
	modo_zona_roja_arboleda = activo
	if _mat_anillo_dispersion:
		_mat_anillo_dispersion.albedo_color = Color(0.95, 0.22, 0.20, 0.92) if activo else Color(0.88, 0.68, 0.28, 0.85)
	if _preview_anillo_dispersion:
		_preview_anillo_dispersion.visible = (activo or modo_pincel_dispersion or modo_auto_casas) and not modo_demolicion
	if _preview_fantasma and activo:
		_preview_fantasma.visible = false

func _asegurar_recursos_zona_roja() -> void:
	if not is_instance_valid(_contenedor_zonas_rojas):
		_contenedor_zonas_rojas = Node3D.new()
		_contenedor_zonas_rojas.name = "ContenedorZonasRojas_Arboleda"
		add_child(_contenedor_zonas_rojas)
	if not _mat_zona_roja:
		_mat_zona_roja = StandardMaterial3D.new()
		_mat_zona_roja.albedo_color = Color(0.92, 0.16, 0.16, 0.36)
		_mat_zona_roja.emission_enabled = true
		_mat_zona_roja.emission = Color(0.95, 0.18, 0.15)
		_mat_zona_roja.emission_energy_multiplier = 0.65
		_mat_zona_roja.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_zona_roja.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_zona_roja.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not _mat_zona_roja_borde:
		_mat_zona_roja_borde = StandardMaterial3D.new()
		_mat_zona_roja_borde.albedo_color = Color(1.0, 0.24, 0.22, 0.88)
		_mat_zona_roja_borde.emission_enabled = true
		_mat_zona_roja_borde.emission = Color(1.0, 0.24, 0.22)
		_mat_zona_roja_borde.emission_energy_multiplier = 0.90
		_mat_zona_roja_borde.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_zona_roja_borde.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_zona_roja_borde.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _muestrear_altura_terreno_segura(pos: Vector3) -> float:
	if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
		var h: float = float(controlador_terreno.obtener_altura(pos))
		if not is_nan(h) and not is_inf(h):
			return h
	return pos.y

func _crear_mesh_zona_roja_disco(centro: Vector3, radio: float) -> MeshInstance3D:
	_asegurar_recursos_zona_roja()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	const SEGS := 24
	const RINGS := 3
	var y_offset := 0.22
	var cy := _muestrear_altura_terreno_segura(centro) + y_offset
	var v_centro := Vector3(centro.x, cy, centro.z)

	var anillos: Array = []
	for r_idx in range(1, RINGS + 1):
		var frac := float(r_idx) / float(RINGS)
		var rad := radio * frac
		var pts_ring: Array[Vector3] = []
		for s in range(SEGS):
			var ang := TAU * float(s) / float(SEGS)
			var px := centro.x + cos(ang) * rad
			var pz := centro.z + sin(ang) * rad
			var py := _muestrear_altura_terreno_segura(Vector3(px, cy, pz)) + y_offset
			pts_ring.append(Vector3(px, py, pz))
		anillos.append(pts_ring)

	# Anillo interior desde centro
	var r0: Array = anillos[0]
	for s in range(SEGS):
		var s_next := (s + 1) % SEGS
		st.add_vertex(v_centro)
		st.add_vertex(r0[s])
		st.add_vertex(r0[s_next])

	# Anillos concéntricos exteriores
	for r_idx in range(1, RINGS):
		var inner_r: Array = anillos[r_idx - 1]
		var outer_r: Array = anillos[r_idx]
		for s in range(SEGS):
			var s_next := (s + 1) % SEGS
			st.add_vertex(inner_r[s])
			st.add_vertex(outer_r[s])
			st.add_vertex(outer_r[s_next])
			st.add_vertex(inner_r[s])
			st.add_vertex(outer_r[s_next])
			st.add_vertex(inner_r[s_next])

	var mi := MeshInstance3D.new()
	mi.name = "ZonaRojaArboledaDisco"
	mi.mesh = st.commit()
	mi.material_override = _mat_zona_roja
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Borde rojo nítido perimetral
	var st_b := SurfaceTool.new()
	st_b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var borde_in := maxf(radio - 0.45, radio * 0.94)
	var outer_ring: Array = anillos[RINGS - 1]
	for s in range(SEGS):
		var s_next := (s + 1) % SEGS
		var ang0 := TAU * float(s) / float(SEGS)
		var ang1 := TAU * float(s_next) / float(SEGS)
		var p_in0 := Vector3(centro.x + cos(ang0) * borde_in, 0.0, centro.z + sin(ang0) * borde_in)
		p_in0.y = _muestrear_altura_terreno_segura(p_in0) + y_offset + 0.04
		var p_in1 := Vector3(centro.x + cos(ang1) * borde_in, 0.0, centro.z + sin(ang1) * borde_in)
		p_in1.y = _muestrear_altura_terreno_segura(p_in1) + y_offset + 0.04
		var p_out0: Vector3 = (outer_ring[s] as Vector3) + Vector3(0.0, 0.04, 0.0)
		var p_out1: Vector3 = (outer_ring[s_next] as Vector3) + Vector3(0.0, 0.04, 0.0)
		st_b.add_vertex(p_in0); st_b.add_vertex(p_out0); st_b.add_vertex(p_out1)
		st_b.add_vertex(p_in0); st_b.add_vertex(p_out1); st_b.add_vertex(p_in1)

	var mi_borde := MeshInstance3D.new()
	mi_borde.name = "BordeZonaRoja"
	mi_borde.mesh = st_b.commit()
	mi_borde.material_override = _mat_zona_roja_borde
	mi_borde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(mi_borde)

	_contenedor_zonas_rojas.add_child(mi)
	return mi

func agregar_marca_zona_roja(pos_mundo: Vector3, radio_override: float = -1.0) -> bool:
	var rad := clampf(radio_override if radio_override > 0.0 else radio_pincel_dispersion, 4.0, 60.0)
	var pos := pos_mundo
	pos.y = _muestrear_altura_terreno_segura(pos)

	var min_sep := maxf(2.5, rad * 0.34)
	var min_sep2 := min_sep * min_sep
	for z in _zonas_rojas_arboleda:
		var zp: Vector3 = z["pos"]
		var d2 := Vector2(zp.x - pos.x, zp.z - pos.z).length_squared()
		if d2 < min_sep2 and absf(float(z["radio"]) - rad) < 2.0:
			return false

	var mi := _crear_mesh_zona_roja_disco(pos, rad)
	_zonas_rojas_arboleda.append({"pos": pos, "radio": rad, "nodo": mi})
	return true

func borrar_zona_roja_en_radio(pos_mundo: Vector3, radio: float) -> int:
	var borradas := 0
	var kept: Array[Dictionary] = []
	for z in _zonas_rojas_arboleda:
		var zp: Vector3 = z["pos"]
		var zr := float(z["radio"])
		var r_hit := maxf(radio, zr * 0.6)
		var d2 := Vector2(zp.x - pos_mundo.x, zp.z - pos_mundo.z).length_squared()
		if d2 <= r_hit * r_hit:
			var nodo = z.get("nodo")
			if is_instance_valid(nodo):
				(nodo as Node).queue_free()
			borradas += 1
		else:
			kept.append(z)
	_zonas_rojas_arboleda = kept
	return borradas

func limpiar_zonas_rojas() -> void:
	for z in _zonas_rojas_arboleda:
		var nodo = z.get("nodo")
		if is_instance_valid(nodo):
			(nodo as Node).queue_free()
	_zonas_rojas_arboleda.clear()

func obtener_cantidad_zonas_rojas() -> int:
	return _zonas_rojas_arboleda.size()

func serializar_zonas_rojas() -> Array:
	var salida: Array = []
	for z in _zonas_rojas_arboleda:
		var zp: Vector3 = z["pos"]
		salida.append([
			snappedf(zp.x, 0.01),
			snappedf(zp.y, 0.01),
			snappedf(zp.z, 0.01),
			snappedf(float(z["radio"]), 0.1)
		])
	return salida

func deserializar_zonas_rojas(lista: Array) -> void:
	limpiar_zonas_rojas()
	for it in lista:
		if it is Array and it.size() >= 4:
			var pos := Vector3(float(it[0]), float(it[1]), float(it[2]))
			var rad := clampf(float(it[3]), 4.0, 60.0)
			var mi := _crear_mesh_zona_roja_disco(pos, rad)
			_zonas_rojas_arboleda.append({"pos": pos, "radio": rad, "nodo": mi})

func _punto_en_zonas_rojas(x: float, z: float, margen_borde: float = 0.0) -> bool:
	for zona in _zonas_rojas_arboleda:
		var zp: Vector3 = zona["pos"]
		var zr := float(zona["radio"])
		var r_util := maxf(zr - margen_borde, zr * 0.45) if margen_borde > 0.0 else zr
		var dx := x - zp.x
		var dz := z - zp.z
		if (dx * dx + dz * dz) <= (r_util * r_util):
			return true
	return false

func pintar_arboleda_en_zonas_rojas() -> int:
	if _zonas_rojas_arboleda.is_empty():
		return 0

	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	var sum_r := 0.0
	const MARGEN_BORDE := 3.9
	for zona in _zonas_rojas_arboleda:
		var zp: Vector3 = zona["pos"]
		var zr := float(zona["radio"])
		min_x = minf(min_x, zp.x - zr)
		max_x = maxf(max_x, zp.x + zr)
		min_z = minf(min_z, zp.z - zr)
		max_z = maxf(max_z, zp.z + zr)
		sum_r += zr

	var avg_r := maxf(sum_r / float(_zonas_rojas_arboleda.size()), 4.0)
	var bbox_w := maxf(max_x - min_x, 1.0)
	var bbox_h := maxf(max_z - min_z, 1.0)

	# Estimar área real de la unión de zonas rojas y recolectar puntos dentro del margen
	const PROBES := 240
	var inside_count := 0
	for _i in range(PROBES):
		var px := randf_range(min_x, max_x)
		var pz := randf_range(min_z, max_z)
		if _punto_en_zonas_rojas(px, pz, MARGEN_BORDE):
			inside_count += 1

	var area_bbox := bbox_w * bbox_h
	var area_union := area_bbox * (float(inside_count) / float(PROBES))
	var area_disco_ref := PI * avg_r * avg_r
	var factor_area := maxf(area_union / maxf(area_disco_ref, 1.0), 1.0)
	var objetivo_total := clampi(int(round(float(densidad_pincel_dispersion) * factor_area)), densidad_pincel_dispersion, 160)

	# Usar el árbol unitario centrado de arboleda_grupo para que toda copa quede dentro del círculo
	var id_mod := "arboleda_unidad"
	var mmi := _obtener_o_crear_multimesh(id_mod)
	if not mmi:
		return 0

	var arr: Array = _transforms_por_modelo.get(id_mod, [])
	var colocadas := 0
	var nuevas_pos: Array[Vector2] = []
	var espaciado := clampf(sqrt(maxf(area_union, area_disco_ref) / float(maxi(objetivo_total, 1))) * 0.55, 2.2, 6.5)
	var espaciado2 := espaciado * espaciado
	var intentos := 0
	var max_intentos := objetivo_total * 18

	while colocadas < objetivo_total and intentos < max_intentos:
		intentos += 1
		var px := randf_range(min_x, max_x)
		var pz := randf_range(min_z, max_z)
		if not _punto_en_zonas_rojas(px, pz, MARGEN_BORDE):
			continue
		# Mantener espaciado en la primera mitad de intentos para rellenar parejo todo el círculo
		if intentos < objetivo_total * 10:
			var muy_cerca := false
			for prev in nuevas_pos:
				var dx := px - prev.x
				var dz := pz - prev.y
				if (dx * dx + dz * dz) < espaciado2:
					muy_cerca = true
					break
			if muy_cerca:
				continue
		var pos_inst := Vector3(px, _muestrear_altura_terreno_segura(Vector3(px, 0.0, pz)), pz)
		var rot_y := randf_range(0.0, TAU)
		var escala := randf_range(0.85, 1.08)
		var t := Transform3D()
		t = t.scaled(Vector3.ONE * escala)
		t = t.rotated(Vector3.UP, rot_y)
		t.origin = pos_inst
		arr.append(t)
		nuevas_pos.append(Vector2(px, pz))
		colocadas += 1

	# Respaldo determinista dentro de los círculos si el muestreo no llenó objetivo_total
	while colocadas < objetivo_total and not _zonas_rojas_arboleda.is_empty():
		var zona: Dictionary = _zonas_rojas_arboleda[colocadas % _zonas_rojas_arboleda.size()]
		var zp: Vector3 = zona["pos"]
		var zr := float(zona["radio"])
		var r_util := maxf(zr - MARGEN_BORDE, zr * 0.45)
		var ang := randf_range(0.0, TAU)
		var dist := sqrt(randf()) * r_util
		var px := zp.x + cos(ang) * dist
		var pz := zp.z + sin(ang) * dist
		var pos_inst := Vector3(px, _muestrear_altura_terreno_segura(Vector3(px, 0.0, pz)), pz)
		var t := Transform3D()
		t = t.scaled(Vector3.ONE * randf_range(0.85, 1.08))
		t = t.rotated(Vector3.UP, randf_range(0.0, TAU))
		t.origin = pos_inst
		arr.append(t)
		colocadas += 1

	_transforms_por_modelo[id_mod] = arr
	_actualizar_buffer_multimesh(id_mod)
	limpiar_zonas_rojas()
	return colocadas

func dispersar_vegetacion(pos_centro: Vector3, id_modelo_override: String = "") -> int:
	var id_mod: String = id_modelo_override if id_modelo_override != "" else id_objeto_seleccionado
	if id_mod == "":
		id_mod = "arbol_sabanero"
	var usar_unidad_arboleda: bool = (id_mod == "arboleda_grupo")
	if usar_unidad_arboleda:
		id_mod = "arboleda_unidad"
		
	var mmi = _obtener_o_crear_multimesh(id_mod)
	if not mmi:
		return 0
		
	var arr: Array = _transforms_por_modelo.get(id_mod, [])
	var colocadas: int = 0
	var r_disp := maxf(radio_pincel_dispersion - 3.9, radio_pincel_dispersion * 0.45) if usar_unidad_arboleda else radio_pincel_dispersion
	
	for i in range(densidad_pincel_dispersion):
		var angulo = randf_range(0.0, TAU)
		var dist = sqrt(randf()) * r_disp
		var offset_xz = Vector2(cos(angulo), sin(angulo)) * dist
		var pos_inst := Vector3(pos_centro.x + offset_xz.x, pos_centro.y, pos_centro.z + offset_xz.y)
		
		# Ajustar al relieve del terreno
		if controlador_terreno and controlador_terreno.has_method("obtener_altura"):
			pos_inst.y = controlador_terreno.obtener_altura(pos_inst)
			
		var rot_y = randf_range(0.0, TAU)
		var escala = randf_range(0.85, 1.08) if usar_unidad_arboleda else randf_range(0.85, 1.25)
		
		var t := Transform3D()
		t = t.scaled(Vector3.ONE * escala)
		t = t.rotated(Vector3.UP, rot_y)
		t.origin = pos_inst
		
		arr.append(t)
		colocadas += 1
		
	_transforms_por_modelo[id_mod] = arr
	_actualizar_buffer_multimesh(id_mod)
	return colocadas

func borrar_vegetacion_en_radio(pos_centro: Vector3, radio: float) -> int:
	var total_borradas: int = 0
	var r2 = radio * radio
	for id_mod in _transforms_por_modelo.keys():
		var arr: Array = _transforms_por_modelo[id_mod]
		var nuevos: Array = []
		for t in arr:
			var tf: Transform3D = t
			var dist2 = Vector2(tf.origin.x - pos_centro.x, tf.origin.z - pos_centro.z).length_squared()
			if dist2 <= r2:
				total_borradas += 1
			else:
				nuevos.append(tf)
		_transforms_por_modelo[id_mod] = nuevos
		_actualizar_buffer_multimesh(id_mod)
	return total_borradas

func limpiar_vegetacion_multimesh() -> void:
	for id_mod in _multimeshes_por_modelo.keys():
		var mmi = _multimeshes_por_modelo[id_mod]
		if is_instance_valid(mmi):
			mmi.queue_free()
	_multimeshes_por_modelo.clear()
	_transforms_por_modelo.clear()

func _asegurar_contenedor_multimesh() -> void:
	if not _contenedor_multimesh or not is_instance_valid(_contenedor_multimesh):
		_contenedor_multimesh = Node3D.new()
		_contenedor_multimesh.name = "ContenedorMultiMesh_Vegetacion"
		add_child(_contenedor_multimesh)

func _obtener_o_crear_multimesh(id_modelo: String) -> MultiMeshInstance3D:
	_asegurar_contenedor_multimesh()
	if _multimeshes_por_modelo.has(id_modelo) and is_instance_valid(_multimeshes_por_modelo[id_modelo]):
		return _multimeshes_por_modelo[id_modelo]
		
	# Extraer malla del prefab del modelo
	var temp_node = GeneradorModelosCiudad.crear_instancia_objeto(id_modelo)
	if not temp_node:
		return null
		
	var mesh_encontrada: Mesh = null
	var mat_encontrado: Material = null
	
	var cola: Array[Node] = [temp_node]
	while not cola.is_empty():
		var n = cola.pop_front()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var mi = n as MeshInstance3D
			mesh_encontrada = mi.mesh
			mat_encontrado = mi.material_override
			if not mat_encontrado and mi.get_surface_override_material_count() > 0:
				mat_encontrado = mi.get_surface_override_material(0)
			_base_transforms_por_modelo[id_modelo] = mi.transform
			break
		for c in n.get_children():
			cola.append(c)
			
	temp_node.queue_free()
	
	if not mesh_encontrada:
		return null
		
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "MMI_%s" % id_modelo
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh_encontrada
	mmi.multimesh = mm
	mmi.visibility_range_end = 0.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if mat_encontrado:
		mmi.material_override = mat_encontrado
		
	_contenedor_multimesh.add_child(mmi)
	_multimeshes_por_modelo[id_modelo] = mmi
	if not _transforms_por_modelo.has(id_modelo):
		_transforms_por_modelo[id_modelo] = []
	return mmi

func _actualizar_buffer_multimesh(id_modelo: String) -> void:
	if not _multimeshes_por_modelo.has(id_modelo):
		return
	var mmi: MultiMeshInstance3D = _multimeshes_por_modelo[id_modelo]
	if not is_instance_valid(mmi) or not mmi.multimesh:
		return
		
	var arr: Array = _transforms_por_modelo.get(id_modelo, [])
	var count = arr.size()
	var base_t: Transform3D = _base_transforms_por_modelo.get(id_modelo, Transform3D.IDENTITY)
	mmi.multimesh.instance_count = count
	for i in range(count):
		mmi.multimesh.set_instance_transform(i, arr[i] * base_t)

func serializar_vegetacion_multimesh() -> Dictionary:
	var res: Dictionary = {}
	for id_mod in _transforms_por_modelo.keys():
		var arr: Array = _transforms_por_modelo[id_mod]
		var ser_arr: Array = []
		for t in arr:
			var tf: Transform3D = t
			ser_arr.append([
				tf.origin.x, tf.origin.y, tf.origin.z,
				tf.basis.get_euler().y,
				tf.basis.get_scale().x
			])
		res[id_mod] = ser_arr
	return res

func deserializar_vegetacion_multimesh(datos: Dictionary) -> void:
	limpiar_vegetacion_multimesh()
	for id_mod in datos.keys():
		var ser_arr = datos[id_mod]
		var transforms: Array = []
		for item in ser_arr:
			var pos := Vector3(item[0], item[1], item[2])
			var rot_y: float = float(item[3])
			var escala: float = float(item[4])
			var t := Transform3D()
			t = t.scaled(Vector3.ONE * escala)
			t = t.rotated(Vector3.UP, rot_y)
			t.origin = pos
			transforms.append(t)
		_transforms_por_modelo[id_mod] = transforms
		_obtener_o_crear_multimesh(id_mod)
		_actualizar_buffer_multimesh(id_mod)

func deserializar_vegetacion_multimesh_progresivo(datos: Dictionary, on_progreso: Callable = Callable()) -> void:
	limpiar_vegetacion_multimesh()
	var claves: Array = datos.keys()
	var total: int = claves.size()
	if total == 0:
		return
	var t_inicio: int = Time.get_ticks_msec()
	for i in range(total):
		var id_mod = claves[i]
		var ser_arr = datos[id_mod]
		var transforms: Array = []
		if ser_arr is Array:
			for item in ser_arr:
				var pos := Vector3(item[0], item[1], item[2])
				var rot_y: float = float(item[3])
				var escala: float = float(item[4])
				var t := Transform3D()
				t = t.scaled(Vector3.ONE * escala)
				t = t.rotated(Vector3.UP, rot_y)
				t.origin = pos
				transforms.append(t)
				if transforms.size() % 200 == 0 and (Time.get_ticks_msec() - t_inicio) >= 18:
					await get_tree().process_frame
					t_inicio = Time.get_ticks_msec()
		_transforms_por_modelo[id_mod] = transforms
		_obtener_o_crear_multimesh(id_mod)
		_actualizar_buffer_multimesh(id_mod)
		if on_progreso.is_valid():
			on_progreso.call(i + 1, total)
		if (Time.get_ticks_msec() - t_inicio) >= 18:
			await get_tree().process_frame
			t_inicio = Time.get_ticks_msec()
