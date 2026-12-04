extends Node
class_name CustomizerComponent

signal mesh_selected(slot_idx)

# Minimal, robust CustomizerComponent compatible with MenuPersonalizacion
# Provides the properties and methods expected by the UI and Taller

@export_group("Nodos de Carrocería")
@export var material_index: int = 0

var wheel_offset_actual: float = 0.0
var wheel_camber_actual: float = 0.0

var neon_node: Node3D = null
var neon_enabled_actual: bool = false
var neon_color_actual: Color = Color.BLUE
var neon_intensity_actual: float = 1.0

var plate_text_actual: String = "ABC 123"
var plate_city_actual: String = "BOGOTÁ"
var plate_is_public_actual: bool = false

var skin_actual_path: String = ""

# Compatibility props used by the UI
var color_actual: Color = Color.WHITE
var metallic_actual: float = 0.0
var roughness_actual: float = 0.5
var specular_actual: float = 0.5

var color_sec_actual: Color = Color.WHITE
var metallic_sec_actual: float = 0.0
var roughness_sec_actual: float = 0.5
var specular_sec_actual: float = 0.5

var glass_color_actual: Color = Color.BLACK
var glass_opacity_actual: float = 0.0

var rims_color_actual: Color = Color.WHITE
var rims_metallic_actual: float = 0.8
var rims_roughness_actual: float = 0.2
var modelo_rines: String = "original"
var bomper_delantero_id: String = "original"
var bomper_trasero_id: String = "original"
var exosto_id: String = "original"
var parrilla_delantera_id: String = "original"
var tanque_id: String = "original"
var escalera_id: String = "original"
var filtro_aire_id: String = "original"

const BOMPER_DELANTERO_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "desc": "Defensa cromada de fábrica", "nodos": ["parachoques_delantero", "Accesorio_parachoquesD"]},
	{"id": "texas", "nombre": "TEXAS CURVO", "desc": "Clásico envolvente con bisel", "nodos": ["Bomper_Texas"]},
	{"id": "heavy", "nombre": "HEAVY DUTY", "desc": "Aerodinámico con toma inferior", "nodos": ["Bomper_HeavyDuty"]},
	{"id": "offroad", "nombre": "OFF-ROAD", "desc": "Defensa alta con mataburro", "nodos": ["Bomper_OffRoad"]},
	{"id": "lowrider", "nombre": "LOW-RIDER", "desc": "Alargado deportivo con faldón", "nodos": ["Bomper_LowRider"]},
]

const BOMPER_TRASERO_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["parachoques_trasero"]},
	{"id": "tbar", "nombre": "T-BAR", "nodos": ["Bomper_Trasero_TBar"]},
	{"id": "california", "nombre": "CALIFORNIA", "nodos": ["Bomper_Trasero_California"]},
	{"id": "tubular", "nombre": "TUBULAR", "nodos": ["Bomper_Trasero_Tubular"]},
	{"id": "offroad", "nombre": "OFF-ROAD", "nodos": ["Bomper_Trasero_OffRoad"]},
	{"id": "lowrider", "nombre": "LOW-RIDER", "nodos": ["Bomper_Trasero_LowRider"]},
	{"id": "deportivov", "nombre": "DEPORTIVO V", "nodos": ["Bomper_Trasero_DeportivoV"]},
]

const EXOSTO_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["GuardaEscape", "GuardaEscape_001"]},
	{"id": "curvo", "nombre": "CURVO CLASICO", "nodos": ["Exosto_CurvoClasico"]},
	{"id": "miter", "nombre": "MITER CUT", "nodos": ["Exosto_MiterCut"]},
	{"id": "bull", "nombre": "BULL HAULER", "nodos": ["Exosto_BullHauler"]},
	{"id": "aussie", "nombre": "AUSSIE ALTO", "nodos": ["Exosto_AussieAlto"]},
	{"id": "lateral", "nombre": "DOBLE LATERAL", "nodos": ["Exosto_LateralDoble"]},
]

const PARRILLA_DELANTERA_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Rejilla_radiador"]},
	{"id": "vertical", "nombre": "BARRAS VERTICALES", "nodos": ["Parrilla_BarrasVerticales"]},
	{"id": "panal", "nombre": "PANAL DEPORTIVO", "nodos": ["Parrilla_PanalDeportiva"]},
	{"id": "cruz", "nombre": "CRUZ BILLET", "nodos": ["Parrilla_CruzBillet"]},
	{"id": "offroad", "nombre": "ARMADA OFF-ROAD", "nodos": ["Parrilla_ArmadaOffRoad"]},
	{"id": "diamante", "nombre": "DIAMANTE CLASICA", "nodos": ["Parrilla_DiamanteClasica"]},
]

const TANQUE_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Cylinder", "Cylinder_002", "Tanques_combustible_002", "Tanques_combustible_003"]},
	{"id": "cilindrico", "nombre": "CILINDRICO PELDANO", "nodos": ["Tanque_CilindricoPeldano"]},
	{"id": "cuadrado", "nombre": "CUADRADO PESADO", "nodos": ["Tanque_CuadradoPesado"]},
	{"id": "doblebala", "nombre": "DOBLE BALA", "nodos": ["Tanque_DobleBala"]},
	{"id": "faldon", "nombre": "FALDON AERO", "nodos": ["Tanque_AerodinamicoFaldon"]},
	{"id": "octagonal", "nombre": "OCTAGONAL BLINDADO", "nodos": ["Tanque_OctagonalBlindado"]},
	{"id": "largo", "nombre": "LARGO EXTRA", "nodos": ["Tanque_LargoExtraCapacidad"]},
	{"id": "lowrider", "nombre": "LOW-RIDER", "nodos": ["Tanque_LowRiderRecortado"]},
	{"id": "retro", "nombre": "RETRO REMACHADO", "nodos": ["Tanque_RetroRemachado"]},
]

const ESCALERA_OPCIONES := [
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Cube_002"]},
	{"id": "clasica", "nombre": "CLASICA PELDANOS", "nodos": ["Escalera_ClasicaPeldanos"]},
	{"id": "cajon", "nombre": "CAJON CROMO", "nodos": ["Escalera_CajonCromo"]},
	{"id": "offroad", "nombre": "TUBULAR OFF-ROAD", "nodos": ["Escalera_TubularOffRoad"]},
	{"id": "lowrider", "nombre": "FALDON LOW-RIDER", "nodos": ["Escalera_FaldonLowRider"]},
	{"id": "doble", "nombre": "ESCALONES DOBLES", "nodos": ["Escalera_EscalonesDobles"]},
]

const FILTRO_AIRE_OPCIONES := [
	{"id": "ninguno", "nombre": "SIN FILTROS", "nodos": [], "sin_malla": true},
	{"id": "original", "nombre": "ORIGINAL", "nodos": ["Filtro_aire"]},
	{"id": "vortox", "nombre": "VORTOX CROMO", "nodos": ["Filtro_VortoxCromo"]},
	{"id": "cono", "nombre": "CONO DEPORTIVO", "nodos": ["Filtro_ConoDeportivo"]},
	{"id": "ciclone", "nombre": "CICLONICO OFF-ROAD", "nodos": ["Filtro_PreFiltroCiclone"]},
	{"id": "retro", "nombre": "DOBLE TOMA RETRO", "nodos": ["Filtro_DobleTomaRetro"]},
	{"id": "aero", "nombre": "AERO BISELADO", "nodos": ["Filtro_AerodinamicoBiselado"]},
]

var materiales_detectados: Array = []
var meshes_materiales_mapeo: Dictionary = {}
var meshes_detectados: Array = []

func _ready() -> void:
	await get_tree().process_frame
	detectar_materiales_personalizables()
	detectar_meshes_personalizables()
	aplicar_bomper_delantero(bomper_delantero_id)
	aplicar_bomper_trasero(bomper_trasero_id)
	aplicar_exosto(exosto_id)
	aplicar_parrilla_delantera(parrilla_delantera_id)
	aplicar_tanque(tanque_id)
	aplicar_escalera(escalera_id)
	aplicar_filtro_aire(filtro_aire_id)
	var parent := get_parent()
	var es_vehiculo_remoto := (
		parent != null
		and multiplayer != null
		and multiplayer.has_multiplayer_peer()
		and multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED
		and not parent.is_multiplayer_authority()
	)
	if not es_vehiculo_remoto:
		cargar_personalizacion()

func detectar_materiales_personalizables() -> void:
	materiales_detectados.clear()
	meshes_materiales_mapeo.clear()
	var parent = get_parent()
	if parent:
		_detectar_materiales_recursivo(parent)
	# Priorizar el material de carrocería en el slot 0 para que aplicar_pintura siempre pinte la carrocería
	for i in range(materiales_detectados.size()):
		var mat: Material = materiales_detectados[i]
		var m_name := mat.resource_name.to_lower() if mat.resource_name != null else ""
		var m_path := mat.resource_path.to_lower() if mat.resource_path != null else ""
		var s_path := ""
		if mat is ShaderMaterial and mat.shader and mat.shader.resource_path != null:
			s_path = mat.shader.resource_path.to_lower()
		if "carroceria" in m_name or "carroceria" in m_path or "carroceria" in s_path or "paint" in m_name:
			if i != 0:
				materiales_detectados.remove_at(i)
				materiales_detectados.insert(0, mat)
			break

func _detectar_materiales_recursivo(nodo: Node) -> void:
	if not nodo:
		return
	if nodo is MeshInstance3D:
		if nodo.material_override and (nodo.material_override is StandardMaterial3D or nodo.material_override is ShaderMaterial):
			_registrar_material(nodo.material_override, nodo, -1)
		for i in range(nodo.get_surface_override_material_count()):
			var mat = nodo.get_surface_override_material(i)
			if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
				_registrar_material(mat, nodo, i)
		if nodo.mesh:
			for i in range(nodo.mesh.get_surface_count()):
				var mat = nodo.get_active_material(i)
				if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
					_registrar_material(mat, nodo, i)
	for hijo in nodo.get_children():
		_detectar_materiales_recursivo(hijo)

func _registrar_material(mat: Material, mesh: MeshInstance3D, index: int) -> void:
	var m_name = mat.resource_name.to_lower() if mat.resource_name != null else ""
	var _path = mat.resource_path.to_lower() if mat.resource_path != null else ""
	if "tire" in m_name or "rubber" in m_name or "caucho" in m_name or "neumatico" in _path:
		return
	if not materiales_detectados.has(mat):
		materiales_detectados.append(mat)
		meshes_materiales_mapeo[mat] = []
	var ya = false
	for item in meshes_materiales_mapeo[mat]:
		if item["mesh"] == mesh and item["index"] == index:
			ya = true
			break
	if not ya:
		meshes_materiales_mapeo[mat].append({"mesh": mesh, "index": index})

func aplicar_color_slot(slot_idx: int, color: Color, metallic: float, roughness: float, specular: float) -> void:
	if slot_idx < 0 or slot_idx >= materiales_detectados.size():
		return
	if slot_idx == 0:
		color_actual = color
		metallic_actual = metallic
		roughness_actual = roughness
		specular_actual = specular
	elif slot_idx == 1:
		color_sec_actual = color
		metallic_sec_actual = metallic
		roughness_sec_actual = roughness
		specular_sec_actual = specular
	var mat_original = materiales_detectados[slot_idx]
	var lista_meshes: Array = meshes_materiales_mapeo.get(mat_original, [])
	var mat_duplicado: Material = null
	for item in lista_meshes:
		var mesh: MeshInstance3D = item["mesh"]
		var index: int = item["index"]
		if not is_instance_valid(mesh):
			continue
		var mat_actual = mesh.material_override if index == -1 else mesh.get_surface_override_material(index)
		if not mat_actual or mat_actual == mat_original:
			if not mat_duplicado:
				mat_duplicado = mat_original.duplicate()
			mat_actual = mat_duplicado
		if mat_actual is StandardMaterial3D:
			mat_actual.albedo_color = color
			mat_actual.metallic = metallic
			mat_actual.roughness = roughness
			mat_actual.metallic_specular = specular
		elif mat_actual is ShaderMaterial:
			var uniform_names: Array = []
			if mat_actual.shader:
				for u in mat_actual.shader.get_shader_uniform_list():
					uniform_names.append(u.get("name", ""))
			for param in ["albedo", "paint_color", "albedo_color", "base_color", "color"]:
				if param in uniform_names or mat_actual.get_shader_parameter(param) != null:
					mat_actual.set_shader_parameter(param, color)
					break
			if "metallic" in uniform_names or mat_actual.get_shader_parameter("metallic") != null:
				mat_actual.set_shader_parameter("metallic", metallic)
			if "roughness" in uniform_names or mat_actual.get_shader_parameter("roughness") != null:
				mat_actual.set_shader_parameter("roughness", roughness)
			if "specular_strength" in uniform_names or mat_actual.get_shader_parameter("specular_strength") != null:
				mat_actual.set_shader_parameter("specular_strength", specular)
		if index == -1:
			mesh.material_override = mat_actual
		else:
			mesh.set_surface_override_material(index, mat_actual)
	if mat_duplicado:
		meshes_materiales_mapeo[mat_duplicado] = lista_meshes
		meshes_materiales_mapeo.erase(mat_original)
		materiales_detectados[slot_idx] = mat_duplicado

func aplicar_offset_ruedas(val: float) -> void:
	wheel_offset_actual = val
	var parent = get_parent()
	if parent:
		for hijo in parent.get_children():
			if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
				for llanta in hijo.get_children():
					if llanta.has_method("aplicar_offset"):
						llanta.aplicar_offset(val)

func aplicar_camber_ruedas(val: float) -> void:
	wheel_camber_actual = val
	var parent = get_parent()
	if parent:
		for hijo in parent.get_children():
			if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
				for llanta in hijo.get_children():
					if "camber_deg" in llanta:
						llanta.camber_deg = val

var _neon_shader_mat: ShaderMaterial = null
const RUTA_SHADER_NEON := "res://shaders/vehiculos/neon_underglow.gdshader"

func _obtener_y_suelo_vehiculo(parent: Node3D) -> float:
	var inv_parent := parent.global_transform.affine_inverse()
	var min_y := INF
	var cola: Array[Node] = [parent]
	while not cola.is_empty():
		var n: Node = cola.pop_back()
		if n is MeshInstance3D and n.mesh and n.name != "NeonUnderglowPlane":
			var mesh_node := n as MeshInstance3D
			var local_xform: Transform3D = inv_parent * mesh_node.global_transform
			var m_aabb: AABB = local_xform * mesh_node.mesh.get_aabb()
			min_y = minf(min_y, m_aabb.position.y)
		for h in n.get_children():
			cola.append(h)
	return (min_y + 0.012) if min_y < INF else 0.012

func _calcular_bounds_vehiculo(parent: Node3D) -> AABB:
	var inv_parent := parent.global_transform.affine_inverse()
	var combined := AABB()
	var has_bounds := false
	if meshes_detectados.is_empty():
		detectar_meshes_personalizables()
	for m in meshes_detectados:
		var mesh_node := m as MeshInstance3D
		if not is_instance_valid(mesh_node) or not mesh_node.mesh:
			continue
		var local_xform: Transform3D = inv_parent * mesh_node.global_transform
		var m_aabb: AABB = local_xform * mesh_node.mesh.get_aabb()
		if not has_bounds:
			combined = m_aabb
			has_bounds = true
		else:
			combined = combined.merge(m_aabb)
	if not has_bounds:
		return AABB(Vector3(-1.0, 0.25, -2.4), Vector3(2.0, 2.0, 4.8))
	return combined

func aplicar_neon(enabled: bool, color: Color, intensity: float) -> void:
	neon_enabled_actual = enabled
	neon_color_actual = color
	neon_intensity_actual = intensity
	var parent = get_parent() as Node3D
	if not parent:
		return
	if not enabled:
		var ex_neon = parent.get_node_or_null("UnderglowNeon")
		if ex_neon:
			ex_neon.queue_free()
		neon_node = null
		return
	if not neon_node or not is_instance_valid(neon_node):
		neon_node = parent.get_node_or_null("UnderglowNeon")
		if not neon_node:
			neon_node = Node3D.new()
			neon_node.name = "UnderglowNeon"
			parent.add_child(neon_node)

			var bounds := _calcular_bounds_vehiculo(parent)
			var cx := bounds.get_center().x
			var cz := bounds.get_center().z
			var area_w := clampf(bounds.size.x * 0.85, 1.3, 2.5)
			var area_l := clampf(bounds.size.z * 0.85, 2.6, 8.2)
			var floor_y := _obtener_y_suelo_vehiculo(parent)

			var area_light := AreaLight3D.new()
			area_light.name = "NeonAreaLight"
			area_light.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			area_light.position = Vector3(cx, floor_y + 0.35, cz)
			area_light.area_size = Vector2(area_w, area_l)
			area_light.area_range = 2.6
			area_light.area_attenuation = 1.25
			area_light.area_normalize_energy = false
			area_light.shadow_enabled = false
			neon_node.add_child(area_light)

	for child in neon_node.get_children():
		if child is AreaLight3D:
			child.light_color = color
			child.light_energy = 0.8 + intensity * 2.2

func aplicar_placa(texto: String, ciudad: String, es_publica: bool) -> void:
	plate_text_actual = texto
	plate_city_actual = ciudad
	plate_is_public_actual = es_publica
	var parent = get_parent()
	if parent:
		_actualizar_placas_recursivo(parent, texto, ciudad, es_publica)

func _actualizar_placas_recursivo(nodo: Node, texto: String, ciudad: String, es_publica: bool) -> void:
	if not nodo:
		return
	var is_placa = nodo.has_method("set_plate") or "plate_text" in nodo
	if is_placa:
		if "plate_text" in nodo:
			nodo.set("plate_text", texto)
		if "city" in nodo:
			nodo.set("city", ciudad)
		if "publico" in nodo:
			nodo.set("publico", es_publica)
		if nodo.has_method("_update_labels"):
			nodo.call("_update_labels")
		if nodo.has_method("_update_color"):
			nodo.call("_update_color")
	for hijo in nodo.get_children():
		_actualizar_placas_recursivo(hijo, texto, ciudad, es_publica)

func aplicar_skin(textura_path: String) -> void:
	skin_actual_path = textura_path
	if textura_path == "" or not ResourceLoader.exists(textura_path):
		return
	var tex = load(textura_path)
	if not tex:
		return
	if materiales_detectados.size() > 0:
		var mat = materiales_detectados[0]
		if mat is StandardMaterial3D:
			mat.albedo_texture = tex

func _obtener_clave_vehiculo() -> String:
	var p := get_parent()
	if not p:
		return "<unknown>"
	if p.has_meta("modelo_id"):
		return str(p.get_meta("modelo_id"))
	var pname := String(p.name)
	if pname.begins_with("Vehiculo_"):
		return "T800_A"
	return pname

const MATERIAL_CROMO_PATH := "res://modelos3d/vehiculos/materiales/cromo.tres"
const SHADER_CROMO_PATH := "res://materiales/Vehiculos/cromo_automotriz.gdshader"

func es_material_cromado(mat: Material) -> bool:
	var sm := mat as ShaderMaterial
	if sm and sm.shader:
		var sp: String = sm.shader.resource_path.to_lower()
		return sp == SHADER_CROMO_PATH.to_lower() or "cromo" in sp
	return false

func _leer_color_material(mat: Material) -> Dictionary:
	if mat is StandardMaterial3D:
		return {"color": mat.albedo_color, "metallic": mat.metallic, "roughness": mat.roughness, "specular": mat.metallic_specular, "cromado": false}
	elif mat is ShaderMaterial:
		var col = null
		for param in ["albedo", "paint_color", "albedo_color", "base_color", "color", "color_cromo"]:
			col = mat.get_shader_parameter(param)
			if col != null:
				break
		if col == null:
			col = Color.WHITE
		var met = mat.get_shader_parameter("metallic")
		if met == null:
			met = mat.get_shader_parameter("metalico")
		var rough = mat.get_shader_parameter("roughness")
		if rough == null:
			rough = mat.get_shader_parameter("rugosidad_base")
		var spec = mat.get_shader_parameter("especular")
		return {
			"color": col,
			"metallic": float(met) if met != null else 0.0,
			"roughness": float(rough) if rough != null else 0.5,
			"specular": float(spec) if spec != null else 0.5,
			"cromado": es_material_cromado(mat)
		}
	return {}

func exportar_personalizacion_dict() -> Dictionary:
	var col_hex_list = []
	var met_list = []
	var rough_list = []
	var spec_list = []
	for mat in materiales_detectados:
		var info := _leer_color_material(mat)
		if not info.is_empty():
			col_hex_list.append((info["color"] as Color).to_html())
			met_list.append(info["metallic"])
			rough_list.append(info["roughness"])
			spec_list.append(info["specular"])

	if meshes_detectados.is_empty():
		detectar_meshes_personalizables()
	var meshes_colores := {}
	for mesh in meshes_detectados:
		if not is_instance_valid(mesh):
			continue
		for entry in obtener_materiales_de_mesh(mesh):
			var s_idx: int = int(entry["surface_idx"])
			var mat: Material = entry["material"]
			var info := _leer_color_material(mat)
			if not info.is_empty():
				var key := String(mesh.name) + ":" + str(s_idx)
				meshes_colores[key] = {
					"color": (info["color"] as Color).to_html(),
					"metallic": info["metallic"],
					"roughness": info["roughness"],
					"specular": info["specular"],
					"cromado": bool(info.get("cromado", false))
				}

	return {
		"colores_slots": col_hex_list,
		"metallic_slots": met_list,
		"roughness_slots": rough_list,
		"specular_slots": spec_list,
		"meshes_colores": meshes_colores,
		"glass_color": glass_color_actual.to_html(),
		"glass_opacity": glass_opacity_actual,
		"rims_color": rims_color_actual.to_html(),
		"rims_metallic": rims_metallic_actual,
		"rims_roughness": rims_roughness_actual,
		"modelo_rines": modelo_rines,
		"wheel_offset": wheel_offset_actual,
		"wheel_camber": wheel_camber_actual,
		"skin": skin_actual_path,
		"neon_enabled": neon_enabled_actual,
		"neon_color": neon_color_actual.to_html(),
		"neon_intensity": neon_intensity_actual,
		"plate_text": plate_text_actual,
		"plate_city": plate_city_actual,
		"plate_is_public": plate_is_public_actual,
		"bomper_delantero": bomper_delantero_id,
		"bomper_trasero": bomper_trasero_id,
		"exosto": exosto_id,
		"parrilla_delantera": parrilla_delantera_id,
		"tanque": tanque_id,
		"escalera": escalera_id,
		"filtro_aire": filtro_aire_id
	}

func guardar_personalizacion() -> void:
	var du := get_node_or_null("/root/DatosUsuario")
	if du:
		var parent_name = _obtener_clave_vehiculo()
		if not "vehiculos_personalizados" in du:
			du.set("vehiculos_personalizados", {})
		var dict := exportar_personalizacion_dict()
		du.get("vehiculos_personalizados")[parent_name] = dict
		du.save_local(true)
		var sb := get_node_or_null("/root/SupabaseManager")
		if sb and sb.has_method("esta_autenticado") and sb.esta_autenticado() and sb.has_method("guardar_perfil"):
			sb.guardar_perfil({"vehiculos_personalizados": du.get("vehiculos_personalizados")})
		print("CustomizerComponent: Personalización guardada para ", parent_name)

func _buscar_dict_personalizacion(dicts: Dictionary, clave: String) -> Dictionary:
	if dicts.has(clave) and dicts[clave] is Dictionary:
		return dicts[clave]
	var aliases := {
		"T800_A": ["T800_Alargada", "T800", "800_Modular"],
		"T800_Alargada": ["T800_A", "T800", "800_Modular"],
		"T800": ["T800_A", "T800_Alargada", "800_Modular"],
		"800_Modular": ["T800_A", "T800_Alargada", "T800"],
		"ToyotaHiace": ["Hiage"],
		"Hiage": ["ToyotaHiace"]
	}
	for alt in aliases.get(clave, []):
		if dicts.has(alt) and dicts[alt] is Dictionary:
			return dicts[alt]
	return {}

func aplicar_personalizacion_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	if materiales_detectados.is_empty():
		detectar_materiales_personalizables()
	var col_list = data.get("colores_slots", [])
	var met_list = data.get("metallic_slots", [])
	var rough_list = data.get("roughness_slots", [])
	var spec_list = data.get("specular_slots", [])
	for i in range(min(col_list.size(), materiales_detectados.size())):
		var col = Color.html(str(col_list[i]))
		var met = float(met_list[i]) if i < met_list.size() else 0.0
		var rough = float(rough_list[i]) if i < rough_list.size() else 0.5
		var spec = float(spec_list[i]) if i < spec_list.size() else 0.5
		aplicar_color_slot(i, col, met, rough, spec)
	var meshes_colores: Dictionary = data.get("meshes_colores", {})
	if not meshes_colores.is_empty():
		if meshes_detectados.is_empty():
			detectar_meshes_personalizables()
		for mesh in meshes_detectados:
			if not is_instance_valid(mesh):
				continue
			for entry in obtener_materiales_de_mesh(mesh):
				var s_idx: int = int(entry["surface_idx"])
				var key := String(mesh.name) + ":" + str(s_idx)
				if meshes_colores.has(key):
					var mc: Dictionary = meshes_colores[key]
					if bool(mc.get("cromado", false)):
						aplicar_cromado_a_mesh_material(mesh, s_idx)
					aplicar_color_a_mesh_material(
						mesh,
						s_idx,
						Color.html(str(mc.get("color", "ffffff"))),
						float(mc.get("metallic", 0.0)),
						float(mc.get("roughness", 0.5)),
						float(mc.get("specular", 0.5))
					)
	if data.has("glass_color") or data.has("glass_opacity"):
		aplicar_vidrios(Color.html(str(data.get("glass_color", "000000"))), float(data.get("glass_opacity", 0.0)))
	if data.has("rims_color") or data.has("rims_metallic") or data.has("rims_roughness"):
		aplicar_color_rines(
			Color.html(str(data.get("rims_color", "ffffff"))),
			float(data.get("rims_metallic", 0.8)),
			float(data.get("rims_roughness", 0.2))
		)
	if data.has("modelo_rines"):
		aplicar_rines(str(data.get("modelo_rines", "original")))
	aplicar_offset_ruedas(float(data.get("wheel_offset", 0.0)))
	aplicar_camber_ruedas(float(data.get("wheel_camber", 0.0)))
	aplicar_neon(bool(data.get("neon_enabled", false)), Color.html(str(data.get("neon_color", "0000ff"))), float(data.get("neon_intensity", 1.0)))
	aplicar_placa(str(data.get("plate_text", "ABC 123")), str(data.get("plate_city", "BOGOTÁ")), bool(data.get("plate_is_public", false)))
	aplicar_bomper_delantero(str(data.get("bomper_delantero", "original")))
	aplicar_bomper_trasero(str(data.get("bomper_trasero", "original")))
	aplicar_exosto(str(data.get("exosto", "original")))
	aplicar_parrilla_delantera(str(data.get("parrilla_delantera", "original")))
	aplicar_tanque(str(data.get("tanque", "original")))
	aplicar_escalera(str(data.get("escalera", "original")))
	aplicar_filtro_aire(str(data.get("filtro_aire", "original")))
	if data.has("skin") and str(data["skin"]) != "":
		aplicar_skin(str(data["skin"]))

func cargar_personalizacion() -> void:
	if materiales_detectados.is_empty():
		detectar_materiales_personalizables()
	var du := get_node_or_null("/root/DatosUsuario")
	if du and "vehiculos_personalizados" in du:
		var parent_name = _obtener_clave_vehiculo()
		var dicts = du.get("vehiculos_personalizados")
		if dicts is Dictionary:
			var data := _buscar_dict_personalizacion(dicts, parent_name)
			if not data.is_empty():
				aplicar_personalizacion_dict(data)

func crear_snapshot() -> Dictionary:
	var slots: Array = []
	for mat in materiales_detectados:
		if mat is StandardMaterial3D:
			slots.append({"color": mat.albedo_color, "metallic": mat.metallic, "roughness": mat.roughness, "specular": mat.metallic_specular})
		elif mat is ShaderMaterial:
			var col = mat.get_shader_parameter("albedo")
			if col == null: col = mat.get_shader_parameter("paint_color")
			if col == null: col = Color.WHITE
			var met = mat.get_shader_parameter("metallic")
			var rough = mat.get_shader_parameter("roughness")
			slots.append({"color": col, "metallic": float(met) if met != null else 0.0, "roughness": float(rough) if rough != null else 0.5, "specular": 0.5})
		else:
			slots.append({})
	var mesh_overrides: Array = []
	if meshes_detectados.is_empty():
		detectar_meshes_personalizables()
	for mesh in meshes_detectados:
		if not is_instance_valid(mesh):
			continue
		var surf_ov: Array = []
		for si in range(mesh.get_surface_override_material_count()):
			surf_ov.append(mesh.get_surface_override_material(si))
		mesh_overrides.append({
			"mesh": mesh,
			"override": mesh.material_override,
			"surfaces": surf_ov
		})
	return {
		"slots": slots,
		"mesh_overrides": mesh_overrides,
		"color": color_actual, "metallic": metallic_actual, "roughness": roughness_actual, "specular": specular_actual,
		"color_sec": color_sec_actual, "metallic_sec": metallic_sec_actual, "roughness_sec": roughness_sec_actual, "specular_sec": specular_sec_actual,
		"glass_color": glass_color_actual, "glass_opacity": glass_opacity_actual,
		"rims_color": rims_color_actual, "rims_metallic": rims_metallic_actual, "rims_roughness": rims_roughness_actual, "modelo_rines": modelo_rines,
		"wheel_offset": wheel_offset_actual, "wheel_camber": wheel_camber_actual,
		"neon_enabled": neon_enabled_actual, "neon_color": neon_color_actual, "neon_intensity": neon_intensity_actual,
		"plate_text": plate_text_actual, "plate_city": plate_city_actual, "plate_is_public": plate_is_public_actual,
		"skin": skin_actual_path,
		"bomper_delantero": bomper_delantero_id,
		"bomper_trasero": bomper_trasero_id,
		"exosto": exosto_id,
		"parrilla_delantera": parrilla_delantera_id,
		"tanque": tanque_id,
		"escalera": escalera_id,
		"filtro_aire": filtro_aire_id
	}

func restaurar_snapshot(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	var mesh_overrides: Array = snap.get("mesh_overrides", [])
	for mo in mesh_overrides:
		var m := mo.get("mesh") as MeshInstance3D
		if not is_instance_valid(m):
			continue
		m.material_override = mo.get("override")
		var surfs: Array = mo.get("surfaces", [])
		for si in range(min(surfs.size(), m.get_surface_override_material_count())):
			m.set_surface_override_material(si, surfs[si])
	var slots: Array = snap.get("slots", [])
	for i in range(min(slots.size(), materiales_detectados.size())):
		var s: Dictionary = slots[i]
		if not s.is_empty():
			aplicar_color_slot(i, s["color"], s["metallic"], s["roughness"], s["specular"])
	color_actual = snap.get("color", color_actual)
	metallic_actual = snap.get("metallic", metallic_actual)
	roughness_actual = snap.get("roughness", roughness_actual)
	specular_actual = snap.get("specular", specular_actual)
	color_sec_actual = snap.get("color_sec", color_sec_actual)
	metallic_sec_actual = snap.get("metallic_sec", metallic_sec_actual)
	roughness_sec_actual = snap.get("roughness_sec", roughness_sec_actual)
	specular_sec_actual = snap.get("specular_sec", specular_sec_actual)
	aplicar_vidrios(snap.get("glass_color", Color.BLACK), float(snap.get("glass_opacity", 0.0)))
	aplicar_color_rines(snap.get("rims_color", Color.WHITE), float(snap.get("rims_metallic", 0.8)), float(snap.get("rims_roughness", 0.2)))
	aplicar_rines(str(snap.get("modelo_rines", "original")))
	aplicar_offset_ruedas(float(snap.get("wheel_offset", 0.0)))
	aplicar_camber_ruedas(float(snap.get("wheel_camber", 0.0)))
	aplicar_neon(bool(snap.get("neon_enabled", false)), snap.get("neon_color", Color.BLUE), float(snap.get("neon_intensity", 1.0)))
	aplicar_placa(str(snap.get("plate_text", "ABC 123")), str(snap.get("plate_city", "BOGOTÁ")), bool(snap.get("plate_is_public", false)))
	aplicar_bomper_delantero(str(snap.get("bomper_delantero", "original")))
	aplicar_bomper_trasero(str(snap.get("bomper_trasero", "original")))
	aplicar_exosto(str(snap.get("exosto", "original")))
	aplicar_parrilla_delantera(str(snap.get("parrilla_delantera", "original")))
	aplicar_tanque(str(snap.get("tanque", "original")))
	aplicar_escalera(str(snap.get("escalera", "original")))
	aplicar_filtro_aire(str(snap.get("filtro_aire", "original")))
	var sk := str(snap.get("skin", ""))
	if sk != "":
		aplicar_skin(sk)

# Wrappers y utilidades para compatibilidad con la UI
func aplicar_pintura(color: Color, metallic: float=0.0, roughness: float=0.5, specular: float=0.5) -> void:
	color_actual = color
	metallic_actual = metallic
	roughness_actual = roughness
	specular_actual = specular
	aplicar_color_slot(0, color, metallic, roughness, specular)

func aplicar_pintura_secundaria(color: Color, metallic: float=0.0, roughness: float=0.5, specular: float=0.5) -> void:
	color_sec_actual = color
	metallic_sec_actual = metallic
	roughness_sec_actual = roughness
	specular_sec_actual = specular
	aplicar_color_slot(1, color, metallic, roughness, specular)

func aplicar_vidrios(color: Color, opacity: float) -> void:
	glass_color_actual = color
	glass_opacity_actual = opacity
	var parent = get_parent()
	if parent:
		_apply_glass_recursively(parent, color, opacity)

func _apply_glass_recursively(nodo: Node, color: Color, opacity: float) -> void:
	if nodo is MeshInstance3D:
		var n_name = nodo.name.to_lower()
		if "glass" in n_name or "vidrio" in n_name or "windshield" in n_name or "window" in n_name:
			for i in range(nodo.get_surface_override_material_count()):
				var mat = nodo.get_surface_override_material(i)
				if not mat and nodo.mesh:
					mat = nodo.get_active_material(i)
				if mat and mat is StandardMaterial3D:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					var c = color
					c.a = clamp(1.0 - opacity, 0.05, 1.0)
					mat.albedo_color = c
					mat.roughness = 0.05
				elif mat and mat is ShaderMaterial:
					if mat.get_shader_parameter("tint_color") != null:
						mat.set_shader_parameter("tint_color", color)
					elif mat.get_shader_parameter("albedo") != null:
						var c2 = color
						c2.a = clamp(1.0 - opacity, 0.05, 1.0)
						mat.set_shader_parameter("albedo", c2)
	for hijo in nodo.get_children():
		_apply_glass_recursively(hijo, color, opacity)

func aplicar_color_rines(color: Color, metallic: float, roughness: float) -> void:
	rims_color_actual = color
	rims_metallic_actual = metallic
	rims_roughness_actual = roughness
	var parent = get_parent()
	if not parent:
		return
	if parent.has_method("aplicar_color_rines"):
		parent.call("aplicar_color_rines", color, metallic, roughness)
	for hijo in parent.get_children():
		if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
			for llanta in hijo.get_children():
				if llanta.has_method("aplicar_color_rin"):
					llanta.aplicar_color_rin(color, metallic, roughness)
				else:
					_apply_color_to_node_meshes(llanta, color, metallic, roughness)

func _apply_color_to_node_meshes(node: Node, color: Color, metallic: float, roughness: float) -> void:
	if node is MeshInstance3D:
		for i in range(node.get_surface_override_material_count()):
			var mat = node.get_surface_override_material(i)
			if not mat and node.mesh:
				mat = node.get_active_material(i)
			if mat and mat is StandardMaterial3D:
				mat.albedo_color = color
				mat.metallic = metallic
				mat.roughness = roughness
			elif mat and mat is ShaderMaterial:
				if mat.get_shader_parameter("albedo") != null:
					mat.set_shader_parameter("albedo", color)
				if mat.get_shader_parameter("metallic") != null:
					mat.set_shader_parameter("metallic", metallic)
				if mat.get_shader_parameter("roughness") != null:
					mat.set_shader_parameter("roughness", roughness)
	for c in node.get_children():
		_apply_color_to_node_meshes(c, color, metallic, roughness)

func _obtener_opciones_variante(tabla: Array) -> Array:
	var disponibles: Array = []
	var parent := get_parent()
	if not parent:
		return disponibles
	var hay_mallas := false
	for opc in tabla:
		for nom in opc.get("nodos", []):
			if parent.find_child(str(nom), true, false) != null:
				hay_mallas = true
				break
		if hay_mallas:
			break
	if not hay_mallas:
		return disponibles
	for opc in tabla:
		if opc.get("sin_malla", false):
			disponibles.append(opc)
			continue
		for nom in opc.get("nodos", []):
			if parent.find_child(str(nom), true, false) != null:
				disponibles.append(opc)
				break
	return disponibles

func _buscar_nodo_vehiculo(nombre: String) -> Node3D:
	var parent := get_parent()
	if not parent:
		return null
	return parent.find_child(nombre, true, false) as Node3D

func _aplicar_variante_nodos(tabla: Array, id_solicitado: String) -> String:
	var elegido := id_solicitado if not id_solicitado.is_empty() else "original"
	var parent := get_parent()
	if not parent:
		return elegido
	var encontrado := false
	var nodos_activos: Array = []
	for opc in tabla:
		if str(opc.get("id", "")) == elegido:
			encontrado = true
			nodos_activos = opc.get("nodos", [])
			break
	if not encontrado and not tabla.is_empty():
		for opc in tabla:
			if str(opc.get("id", "")) == "original":
				encontrado = true
				elegido = "original"
				nodos_activos = opc.get("nodos", [])
				break
		if not encontrado:
			elegido = str(tabla[0].get("id", "original"))
			nodos_activos = tabla[0].get("nodos", [])
	for opc in tabla:
		for nom in opc.get("nodos", []):
			var nodo := parent.find_child(str(nom), true, false) as Node3D
			if nodo:
				nodo.visible = (str(nom) in nodos_activos)
	return elegido

func obtener_opciones_bomper_delantero() -> Array:
	return _obtener_opciones_variante(BOMPER_DELANTERO_OPCIONES)

func obtener_punto_bomper_delantero() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Bomper_Delantero")

func aplicar_bomper_delantero(bomper_id: String) -> void:
	bomper_delantero_id = _aplicar_variante_nodos(BOMPER_DELANTERO_OPCIONES, bomper_id)

func obtener_opciones_bomper_trasero() -> Array:
	return _obtener_opciones_variante(BOMPER_TRASERO_OPCIONES)

func obtener_punto_bomper_trasero() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Bomper_Trasero")

func aplicar_bomper_trasero(bomper_id: String) -> void:
	bomper_trasero_id = _aplicar_variante_nodos(BOMPER_TRASERO_OPCIONES, bomper_id)

func obtener_opciones_exosto() -> Array:
	return _obtener_opciones_variante(EXOSTO_OPCIONES)

func obtener_punto_exosto_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Exostos_Izq")

func obtener_punto_exosto_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Exostos_Der")

func aplicar_exosto(eid: String) -> void:
	exosto_id = _aplicar_variante_nodos(EXOSTO_OPCIONES, eid)

func obtener_opciones_parrilla_delantera() -> Array:
	return _obtener_opciones_variante(PARRILLA_DELANTERA_OPCIONES)

func obtener_punto_parrilla_delantera() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Parrilla_Delantera")

func aplicar_parrilla_delantera(pid: String) -> void:
	parrilla_delantera_id = _aplicar_variante_nodos(PARRILLA_DELANTERA_OPCIONES, pid)

func obtener_opciones_tanque() -> Array:
	return _obtener_opciones_variante(TANQUE_OPCIONES)

func obtener_punto_tanque_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Tanque_Izq")

func obtener_punto_tanque_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Tanque_Der")

func aplicar_tanque(tid: String) -> void:
	tanque_id = _aplicar_variante_nodos(TANQUE_OPCIONES, tid)

func obtener_opciones_escalera() -> Array:
	return _obtener_opciones_variante(ESCALERA_OPCIONES)

func obtener_punto_escalera_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Escalera_Izq")

func obtener_punto_escalera_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Escalera_Der")

func aplicar_escalera(eid: String) -> void:
	escalera_id = _aplicar_variante_nodos(ESCALERA_OPCIONES, eid)

func obtener_opciones_filtro_aire() -> Array:
	return _obtener_opciones_variante(FILTRO_AIRE_OPCIONES)

func obtener_punto_filtro_izq() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Filtro_Izq")

func obtener_punto_filtro_der() -> Node3D:
	return _buscar_nodo_vehiculo("Punto_Filtro_Der")

func aplicar_filtro_aire(fid: String) -> void:
	filtro_aire_id = _aplicar_variante_nodos(FILTRO_AIRE_OPCIONES, fid)

func aplicar_rines(modelo: String) -> void:
	modelo_rines = modelo
	var parent = get_parent()
	if not parent:
		return
	if parent.has_method("aplicar_tipo_ruedas"):
		parent.call("aplicar_tipo_ruedas", modelo)
	for hijo in parent.get_children():
		if hijo.name == "ControladorLlantas" or hijo.name == "controlador_llantas":
			if hijo.has_method("aplicar_modelo_rines"):
				hijo.call("aplicar_modelo_rines", modelo)
			else:
				for llanta in hijo.get_children():
					if "modelo" in llanta:
						llanta.set("modelo", modelo)
					if llanta.has_method("_update_rin_model"):
						llanta.call("_update_rin_model", modelo)


func resaltar_slot(slot_idx: int, taller: Node = null, duracion: float = 0.8, pulses: int = 2) -> void:
	# Resalta y hace parpadear las mallas que corresponden al canal/slot indicado.
	if slot_idx < 0 or slot_idx >= materiales_detectados.size():
		return
	var mat = materiales_detectados[slot_idx]
	var lista = meshes_materiales_mapeo.get(mat, [])
	if lista.size() == 0:
		return

	# Intentar enfocar con la referencia al Taller si fue provista
	var target_entry = lista[0]
	var target_mesh = target_entry.get("mesh")
	if target_mesh and is_instance_valid(target_mesh) and taller and is_instance_valid(taller):
		if taller.has_method("enfocar_nodo"):
			var dist = 3.0
			if target_mesh.mesh:
				var aabb = target_mesh.mesh.get_aabb()
				dist = max(2.0, aabb.size.length() * 0.8)
			taller.call("enfocar_nodo", target_mesh, dist, -45.0, -15.0, Vector3.ZERO)
		else:
			if "target_pivot_pos" in taller:
				taller.target_pivot_pos = target_mesh.global_position
				if "target_distance" in taller:
					taller.target_distance = 3.0

	# Ejecutar parpadeo sobre las entradas (mesh + index)
	_blink_meshes(lista, Color(1.0, 0.9, 0.25, 1.0), duracion, pulses)

func seleccionar_mesh(mesh: MeshInstance3D, taller: Node = null, duracion: float = 0.8, pulses: int = 2) -> void:
	# Busca el slot/material asociado a la malla y lo selecciona (notifica UI)
	if not mesh or not is_instance_valid(mesh):
		return
	for i in range(materiales_detectados.size()):
		var mat = materiales_detectados[i]
		var lista = meshes_materiales_mapeo.get(mat, [])
		for entry in lista:
			if entry.get("mesh") == mesh:
				# seleccionar y notificar
				resaltar_slot(i, taller, duracion, pulses)
				emit_signal("mesh_selected", i)
				return

func _blink_meshes(entries: Array, highlight: Color, duracion: float, pulses: int = 2) -> void:
	# Parpadea creando overrides temporales de material (no modifica recursos compartidos)
	var backups := []
	for entry in entries:
		var mesh = entry.get("mesh")
		var index = entry.get("index")
		if not mesh or not is_instance_valid(mesh):
			continue
		var original = null
		if index == -1:
			original = mesh.material_override
		else:
			original = mesh.get_surface_override_material(index)
		backups.append({"mesh": mesh, "index": index, "original": original})

	var step = max(0.02, duracion / float(max(1, pulses) * 2))
	for i in range(pulses):
		# Aplicar highlight (material duplicado)
		for b in backups:
			var mesh = b.mesh
			var index = b.index
			var orig = b.original
			var dup = null
			if orig:
				dup = orig.duplicate()
			else:
				dup = StandardMaterial3D.new()
			if dup is StandardMaterial3D:
				dup.albedo_color = highlight
				dup.roughness = 0.1
				dup.metallic = 0.95
			elif dup is ShaderMaterial:
				if dup.get_shader_parameter("albedo") != null:
					dup.set_shader_parameter("albedo", highlight)
			if index == -1:
				mesh.material_override = dup
			else:
				mesh.set_surface_override_material(index, dup)

		await get_tree().create_timer(step).timeout

		# Restaurar originales
		for b in backups:
			var mesh = b.mesh
			var index = b.index
			var orig = b.original
			if index == -1:
				mesh.material_override = orig
			else:
				mesh.set_surface_override_material(index, orig)

		await get_tree().create_timer(step).timeout

# ═══════════════════════════════════════════════════════════════════════
# Métodos avanzados para Personalización por Objetos e Isolation X-Ray
# ═══════════════════════════════════════════════════════════════════════

func detectar_meshes_personalizables() -> void:
	meshes_detectados.clear()
	var parent = get_parent()
	if parent:
		_detectar_meshes_recursivo(parent)

func _detectar_meshes_recursivo(nodo: Node) -> void:
	if not nodo:
		return
	if nodo.name.to_lower() == "excluir":
		return
	if nodo is MeshInstance3D:
		var n_name = nodo.name.to_lower()
		var parent_name = nodo.get_parent().name.to_lower() if nodo.get_parent() else ""
		if "llanta" in n_name or "wheel" in n_name or "rin" in n_name or "tire" in n_name or "rubber" in n_name or "caucho" in n_name:
			pass
		elif "llanta" in parent_name or "wheel" in parent_name or "rin" in parent_name or "controlador" in parent_name:
			pass
		else:
			var mats = obtener_materiales_de_mesh(nodo)
			if mats.size() > 0:
				meshes_detectados.append(nodo)
	for hijo in nodo.get_children():
		_detectar_meshes_recursivo(hijo)

func obtener_materiales_de_mesh(mesh: MeshInstance3D) -> Array:
	var result = []
	if not mesh or not is_instance_valid(mesh):
		return result
		
	var ya_agregados = []
	
	if mesh.material_override and (mesh.material_override is StandardMaterial3D or mesh.material_override is ShaderMaterial):
		var mat = mesh.material_override
		result.append({"surface_idx": -1, "material": mat})
		ya_agregados.append(mat)
		
	for i in range(mesh.get_surface_override_material_count()):
		var mat = mesh.get_surface_override_material(i)
		if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
			if not mat in ya_agregados:
				result.append({"surface_idx": i, "material": mat})
				ya_agregados.append(mat)
				
	if mesh.mesh:
		for i in range(mesh.mesh.get_surface_count()):
			var override_exists = false
			for entry in result:
				if entry["surface_idx"] == i or entry["surface_idx"] == -1:
					override_exists = true
					break
			if not override_exists:
				var mat = mesh.get_active_material(i)
				if mat and (mat is StandardMaterial3D or mat is ShaderMaterial):
					if not mat in ya_agregados:
						result.append({"surface_idx": i, "material": mat})
						ya_agregados.append(mat)
	return result

var xray_material: StandardMaterial3D = null
var xray_backups: Dictionary = {}

func _obtener_material_xray() -> StandardMaterial3D:
	if not xray_material:
		xray_material = StandardMaterial3D.new()
		xray_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		xray_material.albedo_color = Color(0.3, 0.4, 0.5, 0.15)
		xray_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return xray_material

func activar_xray_para_mesh(mesh_seleccionado: MeshInstance3D) -> void:
	desactivar_xray()
	var xray_mat = _obtener_material_xray()
	for mesh in meshes_detectados:
		if not is_instance_valid(mesh):
			continue
		if mesh == mesh_seleccionado:
			continue
		xray_backups[mesh] = mesh.material_override
		mesh.material_override = xray_mat

func desactivar_xray() -> void:
	for mesh in xray_backups.keys():
		if is_instance_valid(mesh):
			mesh.material_override = xray_backups[mesh]
	xray_backups.clear()

func aplicar_color_a_mesh_material(mesh: MeshInstance3D, surface_idx: int, color: Color, metallic: float, roughness: float, specular: float) -> Material:
	if not is_instance_valid(mesh):
		return null
	var mat_original: Material = null
	if surface_idx == -1:
		mat_original = mesh.material_override
		if not mat_original:
			var mats = obtener_materiales_de_mesh(mesh)
			if mats.size() > 0:
				mat_original = mats[0]["material"]
				surface_idx = mats[0]["surface_idx"]
	else:
		mat_original = mesh.get_surface_override_material(surface_idx)
		if not mat_original and mesh.mesh:
			mat_original = mesh.get_active_material(surface_idx)
			
	if not mat_original:
		return null
		
	if mat_original == xray_material:
		var backup = xray_backups.get(mesh)
		if backup:
			mat_original = backup
		else:
			return null
			
	var mat_actual = mat_original
	if mat_original.resource_path != "":
		mat_actual = mat_original.duplicate()
		_asignar_material_a_mesh(mesh, surface_idx, mat_actual)
			
	if mat_actual is StandardMaterial3D:
		mat_actual.albedo_color = color
		mat_actual.metallic = metallic
		mat_actual.roughness = roughness
		mat_actual.metallic_specular = specular
	elif mat_actual is ShaderMaterial:
		var uniform_names: Array = []
		if mat_actual.shader:
			for u in mat_actual.shader.get_shader_uniform_list():
				uniform_names.append(u.get("name", ""))
		for param in ["albedo", "paint_color", "albedo_color", "base_color", "color", "color_cromo"]:
			if param in uniform_names or mat_actual.get_shader_parameter(param) != null:
				mat_actual.set_shader_parameter(param, color)
				break
		if "metallic" in uniform_names or mat_actual.get_shader_parameter("metallic") != null:
			mat_actual.set_shader_parameter("metallic", metallic)
		elif "metalico" in uniform_names or mat_actual.get_shader_parameter("metalico") != null:
			mat_actual.set_shader_parameter("metalico", metallic)
		if "roughness" in uniform_names or mat_actual.get_shader_parameter("roughness") != null:
			mat_actual.set_shader_parameter("roughness", roughness)
		elif "rugosidad_base" in uniform_names or mat_actual.get_shader_parameter("rugosidad_base") != null:
			mat_actual.set_shader_parameter("rugosidad_base", roughness)
		if "especular" in uniform_names or mat_actual.get_shader_parameter("especular") != null:
			mat_actual.set_shader_parameter("especular", specular)
			
	_registrar_material_mesh(mesh, surface_idx, mat_original, mat_actual)

	var mat_idx = materiales_detectados.find(mat_actual)
	if mat_idx == 0:
		color_actual = color
		metallic_actual = metallic
		roughness_actual = roughness
		specular_actual = specular

	return mat_actual

func _asignar_material_a_mesh(mesh: MeshInstance3D, surface_idx: int, mat: Material) -> void:
	if surface_idx == -1:
		mesh.material_override = mat
	else:
		mesh.set_surface_override_material(surface_idx, mat)

func _registrar_material_mesh(mesh: MeshInstance3D, surface_idx: int, mat_anterior: Material, mat_nuevo: Material) -> void:
	if mesh in xray_backups and surface_idx == -1:
		xray_backups[mesh] = mat_nuevo
	var mat_idx := materiales_detectados.find(mat_anterior)
	if mat_idx != -1:
		materiales_detectados[mat_idx] = mat_nuevo
	elif not materiales_detectados.has(mat_nuevo):
		materiales_detectados.append(mat_nuevo)
	if not meshes_materiales_mapeo.has(mat_nuevo):
		meshes_materiales_mapeo[mat_nuevo] = []
	for entry in meshes_materiales_mapeo[mat_nuevo]:
		if entry["mesh"] == mesh and entry["index"] == surface_idx:
			return
	meshes_materiales_mapeo[mat_nuevo].append({"mesh": mesh, "index": surface_idx})

func aplicar_cromado_a_mesh_material(mesh: MeshInstance3D, surface_idx: int) -> Material:
	if not is_instance_valid(mesh) or not ResourceLoader.exists(MATERIAL_CROMO_PATH):
		return null
	var mat_anterior: Material = mesh.material_override if surface_idx == -1 else (mesh.get_surface_override_material(surface_idx) if mesh.get_surface_override_material(surface_idx) else (mesh.get_active_material(surface_idx) if mesh.mesh else null))
	var base_cromo := load(MATERIAL_CROMO_PATH) as Material
	if not base_cromo:
		return null
	var mat_cromo := base_cromo.duplicate() as Material
	_asignar_material_a_mesh(mesh, surface_idx, mat_cromo)
	_registrar_material_mesh(mesh, surface_idx, mat_anterior, mat_cromo)
	return mat_cromo

func quitar_cromado_a_mesh_material(mesh: MeshInstance3D, surface_idx: int, color: Color, metallic: float = 0.25, roughness: float = 0.20, specular: float = 0.50) -> Material:
	if not is_instance_valid(mesh):
		return null
	var mat_anterior: Material = mesh.material_override if surface_idx == -1 else (mesh.get_surface_override_material(surface_idx) if mesh.get_surface_override_material(surface_idx) else (mesh.get_active_material(surface_idx) if mesh.mesh else null))
	var mat_std := StandardMaterial3D.new()
	mat_std.albedo_color = color
	mat_std.metallic = metallic
	mat_std.roughness = roughness
	mat_std.metallic_specular = specular
	_asignar_material_a_mesh(mesh, surface_idx, mat_std)
	_registrar_material_mesh(mesh, surface_idx, mat_anterior, mat_std)
	return mat_std
